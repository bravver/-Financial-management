/**
 * 分类结果接口
 */
export interface ClassificationResult {
  categoryName: string;
  confidence: 'high' | 'medium' | 'none';
  matchedKeywords: string[];
}

/**
 * 分类关键词映射
 */
const KEYWORDS_MAP: Map<string, string[]> = new Map([
  ['餐饮', ['饭', '餐', '外卖', '食堂', '火锅', '奶茶', '咖啡', '早饭', '午饭', '晚饭', '午餐', '晚餐', '早餐', '聚餐', '小吃', '面', '米线', '面包', '蛋糕', '零食', '水果', '饮料', '酒', '烤', '炒', '煮', '蒸', '自助', '大排档', '夜宵', '烧烤', '汉堡', '披萨', '寿司', '沙拉', '快餐', '便当', '盒饭', '套餐', '点餐', '结账', '买单', 'KFC', '肯德基', '麦当劳', '麦当当', '金拱门', '必胜客', '星巴克', '瑞幸', '喜茶', '奈雪', '蜜雪冰城', '华莱士', '德克士', '塔斯汀', '永和大王', '真功夫', '吉野家', '呷哺呷哺', '海底捞', '西贝', '外婆家', '湘菜', '川菜', '粤菜', '鲁菜', '苏菜', '浙菜', '闽菜', '徽菜', '兰州拉面', '沙县小吃', '黄焖鸡', '麻辣烫', '冒菜', '串串', '钵钵鸡', '炸鸡', '薯条', '可乐', '雪碧', '芬达', '奶茶店', '咖啡店', '甜品', '冰淇淋', '西餐', '日料', '韩餐', '泰餐']],
  ['交通', ['打车', '地铁', '公交', '高铁', '火车', '机票', '滴滴', '出行', '加油', '停车', '共享单车', '骑行', '出租', '网约车', '过路费', 'ETC']],
  ['购物', ['淘宝', '京东', '拼多多', '天猫', '唯品会', '闲鱼', '超市', '便利店', '网购', '数码', '电器', '家具', '手机', '日用品', '洗发水', '沐浴露', '牙膏']],
  ['娱乐', ['电影', '游戏', 'KTV', '剧本杀', '密室', '网吧', '会员', '充值', '门票', '演唱会', '音乐节', '展览', '桌游', '麻将', '扑克']],
  ['学习', ['书', '文具', '打印', '课程', '培训', '考试', '报名', '教材', '笔', '本子', '网课', '题库', '图书馆', '论文', '知网']],
  ['居住', ['房租', '水电', '物业', '网费', '话费', '暖气', '电费', '水费', '燃气', '宽带']],
  ['医疗', ['药', '医院', '挂号', '体检', '牙科', '眼药', '感冒', '口罩', '医保', '诊所', '急诊']],
  ['服饰', ['衣服', '裤子', '鞋', '帽子', '包', '饰品', '围巾', '皮带', '袜子', '内衣', '外套', 'T恤', '衬衫', '裙子', '试衣', '尺码', '穿搭', '潮牌', '运动鞋', '皮鞋']],
  ['日用', ['纸巾', '洗衣液', '垃圾袋', '毛巾', '牙刷', '杯子', '碗', '筷子', '厨房', '卫生间', '护肤', '化妆', '洗面奶']]
]);

/**
 * 中文关键词分类器
 */
export class KeywordClassifier {
  /**
   * 根据文本内容分类
   * @param text 备注文本
   * @returns 分类结果
   */
  static classify(text: string): ClassificationResult {
    try {
      if (!text || text.trim().length === 0) {
        return {
          categoryName: '',
          confidence: 'none',
          matchedKeywords: []
        };
      }

      let bestResult: ClassificationResult = {
        categoryName: '',
        confidence: 'none',
        matchedKeywords: []
      };

      // 遍历所有分类
      KEYWORDS_MAP.forEach((keywords: string[], categoryName: string) => {
        const matchedKeywords: string[] = [];
        
        // 统计命中关键词
        for (const keyword of keywords) {
          if (text.indexOf(keyword) !== -1) {
            matchedKeywords.push(keyword);
          }
        }

        // 计算置信度
        let confidence: 'high' | 'medium' | 'none' = 'none';
        if (matchedKeywords.length >= 2) {
          confidence = 'high';
        } else if (matchedKeywords.length === 1) {
          confidence = 'medium';
        }

        // 更新最佳结果（优先选择置信度更高的）
        if (confidence === 'high' && bestResult.confidence !== 'high') {
          bestResult = { categoryName, confidence, matchedKeywords };
        } else if (confidence === 'medium' && bestResult.confidence === 'none') {
          bestResult = { categoryName, confidence, matchedKeywords };
        }
      });

      return bestResult;
    } catch (error) {
      console.error('KeywordClassifier classify error:', error);
      return {
        categoryName: '',
        confidence: 'none',
        matchedKeywords: []
      };
    }
  }
}
