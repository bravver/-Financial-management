import { ClassificationResult } from './KeywordClassifier';

/**
 * 神经网络分类器（骨架）
 * Phase 2 预留：基于 .ms 模型的文本分类
 */
export class NNClassifier {
  /**
   * 根据文本内容分类
   * @param text 备注文本
   * @returns 分类结果
   * 
   * TODO Phase 2 实现步骤：
   * 1. 加载 .ms 模型文件（使用 mindspore-lite）
   * 2. 文本预处理（分词、向量化）
   * 3. NN 推理（输入向量 -> 输出概率分布）
   * 4. 解析结果（取最高概率分类）
   */
  static classify(text: string): ClassificationResult {
    try {
      // Phase 1: 直接返回 none，等待 Phase 2 实现
      return {
        categoryName: '',
        confidence: 'none',
        matchedKeywords: []
      };
    } catch (error) {
      // 静默降级，返回 none
      console.error('NNClassifier classify error:', error);
      return {
        categoryName: '',
        confidence: 'none',
        matchedKeywords: []
      };
    }
  }
}
