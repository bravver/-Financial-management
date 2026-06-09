import { Category } from '../model/Category';
import { Transaction, TransactionInit } from '../model/Transaction';
import { DatabaseHelper } from '../model/DatabaseHelper';
import { KeywordClassifier, ClassificationResult } from '../ai/KeywordClassifier';
import { getCurrentDate } from '../common/utils';

/**
 * 解析结果接口
 */
export interface ParseResult {
  amount: number | null;
  note: string;
  categoryName: string | null;
  confidence: 'high' | 'medium' | 'none';
  matchedKeywords: string[];
  success: boolean;
}

/**
 * 记账页视图模型
 */
@ObservedV2
export class AddTransactionVM {
  @Trace amount: string = '';
  @Trace note: string = '';
  @Trace selectedCategoryId: number = 0;
  @Trace type: number = 0; // 0支出 1收入
  @Trace date: string = getCurrentDate();
  @Trace expenseCategories: Category[] = [];
  @Trace incomeCategories: Category[] = [];
  @Trace aiResult: ClassificationResult | null = null;
  @Trace showAIRecommend: boolean = false;
  @Trace recommendedCategory: Category | null = null;

  // 一句话记账相关
  @Trace quickInput: string = '';
  @Trace parseResult: ParseResult | null = null;
  @Trace showParseCard: boolean = false;
  @Trace showManualForm: boolean = false;

  // 编辑模式
  @Trace editTransactionId: number = 0; // 0表示新增模式，>0表示编辑模式

  private debounceTimer: number = 0;

  /**
   * 加载分类列表
   */
  async loadCategories(): Promise<void> {
    try {
      const db = DatabaseHelper.getInstance();
      const allCategories = await db.getAllCategories();
      
      // 创建新数组确保触发 @Trace 更新
      const expenseList: Category[] = [];
      const incomeList: Category[] = [];
      
      for (const c of allCategories) {
        if (c.type === 0) {
          expenseList.push(c);
        } else {
          incomeList.push(c);
        }
      }
      
      this.expenseCategories = expenseList;
      this.incomeCategories = incomeList;
      
      console.info('[AddTransactionVM] 分类加载完成: 支出=' + this.expenseCategories.length + ', 收入=' + this.incomeCategories.length);
    } catch (error) {
      console.error('AddTransactionVM loadCategories error:', error);
    }
  }

  /**
   * 加载账单数据（编辑模式）
   */
  async loadTransaction(id: number): Promise<void> {
    try {
      const db = DatabaseHelper.getInstance();
      const transaction = await db.getTransactionById(id);
      
      if (transaction) {
        this.editTransactionId = id;
        this.amount = transaction.amount.toString();
        this.note = transaction.note;
        this.selectedCategoryId = transaction.categoryId;
        this.type = transaction.type;
        this.date = transaction.date;
        // 编辑模式下隐藏一句话记账，显示手动表单
        this.showParseCard = false;
        this.showManualForm = true;
        console.info('[AddTransactionVM] 加载账单成功:', id);
      } else {
        console.error('[AddTransactionVM] 未找到账单:', id);
      }
    } catch (error) {
      console.error('[AddTransactionVM] loadTransaction error:', error);
    }
  }

  /**
   * 解析自然语言输入
   * @param text 用户输入的自然语言描述
   */
  parseInput(text: string): ParseResult {
    const result: ParseResult = {
      amount: null,
      note: '',
      categoryName: null,
      confidence: 'none',
      matchedKeywords: [],
      success: false
    };

    if (!text || text.trim().length === 0) {
      return result;
    }

    const trimmedText = text.trim();
    let extractedAmount: number | null = null;
    let matchedText: string = '';

    // 按优先级匹配金额模式
    // 1. ¥符号格式：¥12.5
    const yuanMatch = trimmedText.match(/¥\s*(\d+\.?\d*)/);
    if (yuanMatch && yuanMatch.length >= 2) {
      const num = parseFloat(yuanMatch[1] ?? '');
      if (!isNaN(num) && num > 0) {
        extractedAmount = num;
        matchedText = yuanMatch[0] ?? '';
      }
    }

    // 2. 元格式：12.5元、12 元
    if (extractedAmount === null) {
      const yuanMatch2 = trimmedText.match(/(\d+\.?\d*)\s*元/);
      if (yuanMatch2 && yuanMatch2.length >= 2) {
        const num = parseFloat(yuanMatch2[1] ?? '');
        if (!isNaN(num) && num > 0) {
          extractedAmount = num;
          matchedText = yuanMatch2[0] ?? '';
        }
      }
    }

    // 3. 块格式：12.5块、12块、12块钱
    if (extractedAmount === null) {
      const kuaiMatch = trimmedText.match(/(\d+\.?\d*)\s*块(?:钱)?/);
      if (kuaiMatch && kuaiMatch.length >= 2) {
        const num = parseFloat(kuaiMatch[1] ?? '');
        if (!isNaN(num) && num > 0) {
          extractedAmount = num;
          matchedText = kuaiMatch[0] ?? '';
        }
      }
    }

    // 4. 纯数字（取最后一个数字）
    if (extractedAmount === null) {
      const allNumbers = trimmedText.match(/\d+\.?\d*/g);
      if (allNumbers && allNumbers.length > 0) {
        const lastNum = allNumbers[allNumbers.length - 1];
        if (lastNum) {
          const num = parseFloat(lastNum);
          if (!isNaN(num) && num > 0) {
            extractedAmount = num;
            matchedText = lastNum;
          }
        }
      }
    }

    result.amount = extractedAmount;

    // 提取备注：从原文中移除金额部分
    let noteText = trimmedText;
    if (matchedText.length > 0) {
      noteText = noteText.replace(matchedText, '');
    }
    // 去除多余空格
    noteText = noteText.replace(/\s+/g, ' ').trim();
    // 如果备注为空，使用默认值
    result.note = noteText.length > 0 ? noteText : '其他消费';

    // 自动分类
    if (result.note.length > 0) {
      const classifyResult = KeywordClassifier.classify(result.note);
      result.categoryName = classifyResult.categoryName || null;
      result.confidence = classifyResult.confidence;
      result.matchedKeywords = classifyResult.matchedKeywords;
    }

    // 判断解析是否成功
    result.success = result.amount !== null && result.amount > 0;

    return result;
  }

  /**
   * 一句话输入变更（防抖解析）
   */
  onQuickInputChanged(text: string): void {
    this.quickInput = text;
    
    // 清除之前的定时器
    if (this.debounceTimer !== 0) {
      clearTimeout(this.debounceTimer);
    }
    
    // 500ms 防抖
    this.debounceTimer = setTimeout(() => {
      this.parseQuickInput();
    }, 500);
  }

  /**
   * 执行解析并更新状态
   */
  private parseQuickInput(): void {
    if (!this.quickInput || this.quickInput.trim().length === 0) {
      this.parseResult = null;
      this.showParseCard = false;
      return;
    }

    console.info('[AddTransactionVM] 开始解析快速输入:', this.quickInput);
    const result = this.parseInput(this.quickInput);
    this.parseResult = result;
    this.showParseCard = true;
    
    console.info('[AddTransactionVM] 解析结果:', JSON.stringify({
      amount: result.amount,
      note: result.note,
      categoryName: result.categoryName,
      confidence: result.confidence,
      success: result.success
    }));

    // 如果解析成功，自动回填表单
    if (result.success) {
      this.amount = result.amount !== null ? result.amount.toString() : '';
      this.note = result.note;
      console.info('[AddTransactionVM] 自动回填: amount=' + this.amount + ', note=' + this.note);

      // 如果匹配到分类，自动选中
      if (result.categoryName && result.confidence !== 'none') {
        const matchedCategory = this.expenseCategories.find(
          (c: Category) => c.name === result.categoryName
        );
        if (matchedCategory) {
          this.recommendedCategory = matchedCategory;
          // 高置信度：直接自动选中，不弹窗
          if (result.confidence === 'high') {
            this.selectedCategoryId = matchedCategory.id;
            this.showAIRecommend = false;
            console.info('[AddTransactionVM] 高置信度匹配，自动选中分类:', matchedCategory.name);
          } else {
            // 中/低置信度：显示推荐弹窗，让用户确认
            this.aiResult = {
              categoryName: result.categoryName,
              confidence: result.confidence,
              matchedKeywords: result.matchedKeywords
            };
            this.showAIRecommend = true;
          }
        }
      } else {
        // 分类未匹配：展示解析卡片但展开手动表单
        this.showManualForm = true;
      }
    } else {
      // 解析不完整：展开手动表单补充
      this.showManualForm = true;
    }
  }

  /**
   * 接受解析结果
   */
  acceptParseResult(): void {
    if (this.parseResult && this.parseResult.success) {
      this.amount = this.parseResult.amount !== null ? this.parseResult.amount.toString() : '';
      this.note = this.parseResult.note;
      
      if (this.recommendedCategory) {
        this.selectedCategoryId = this.recommendedCategory.id;
      }
    }
    this.showAIRecommend = false;
  }

  /**
   * 保存前自动接受解析结果（兜底：防止用户未手动接受就保存）
   */
  private autoAcceptBeforeSave(): void {
    // 如果有快速输入但还没解析，立即解析
    if (this.quickInput && this.quickInput.trim().length > 0 && !this.parseResult) {
      console.info('[AddTransactionVM] 保存前立即解析快速输入');
      this.parseQuickInput();
    }
    
    // 如果有解析结果但金额未设置，从解析结果中获取
    if (this.parseResult && this.parseResult.success) {
      if (this.amount === '' && this.parseResult.amount !== null) {
        this.amount = this.parseResult.amount.toString();
        console.info('[AddTransactionVM] 从解析结果获取金额:', this.amount);
      }
      if (this.note === '' && this.parseResult.note) {
        this.note = this.parseResult.note;
        console.info('[AddTransactionVM] 从解析结果获取备注:', this.note);
      }
    }
    
    // 如果分类未选中，且存在推荐分类，自动接受
    if (this.selectedCategoryId === 0 && this.recommendedCategory) {
      this.selectedCategoryId = this.recommendedCategory.id;
      console.info('[AddTransactionVM] 自动接受推荐分类:', this.recommendedCategory.name);
    }
  }

  /**
   * 展开手动表单
   */
  expandManualForm(): void {
    this.showManualForm = true;
    // 如果有解析结果，先回填
    if (this.parseResult) {
      if (this.parseResult.amount !== null) {
        this.amount = this.parseResult.amount.toString();
      }
      if (this.parseResult.note) {
        this.note = this.parseResult.note;
      }
    }
  }

  /**
   * 保存账单
   */
  async save(): Promise<number> {
    // 保存前自动接受解析结果（兜底）
    this.autoAcceptBeforeSave();

    // 打印当前状态用于调试
    console.info('[AddTransactionVM] 保存前状态: amount=' + this.amount + 
      ', note=' + this.note + 
      ', selectedCategoryId=' + this.selectedCategoryId + 
      ', type=' + this.type + 
      ', date=' + this.date +
      ', parseResult=' + (this.parseResult ? '有' : '无') +
      ', recommendedCategory=' + (this.recommendedCategory ? this.recommendedCategory.name : '无'));

    // 校验金额
    const amountValue = parseFloat(this.amount);
    if (isNaN(amountValue) || amountValue <= 0) {
      console.error('[AddTransactionVM] 金额校验失败, amount="' + this.amount + '"');
      throw new Error('请输入有效金额（当前：' + (this.amount || '空') + '）');
    }
    
    // 校验分类
    if (this.selectedCategoryId === 0) {
      console.error('[AddTransactionVM] 分类校验失败: selectedCategoryId=0');
      throw new Error('请选择分类');
    }
    
    try {
      const db = DatabaseHelper.getInstance();
      
      const init: TransactionInit = {
        amount: amountValue,
        type: this.type,
        categoryId: this.selectedCategoryId,
        note: this.note,
        date: this.date,
        createdAt: new Date().toISOString()
      };
      
      console.info('[AddTransactionVM] 准备保存账单:', JSON.stringify({
        amount: init.amount,
        type: init.type,
        categoryId: init.categoryId,
        note: init.note,
        date: init.date
      }));

      const transaction = new Transaction(init);
      let rowId: number;

      if (this.editTransactionId > 0) {
        // 编辑模式：更新现有账单
        const success = await db.updateTransaction(this.editTransactionId, transaction);
        if (success) {
          rowId = this.editTransactionId;
          console.info('[AddTransactionVM] 更新成功, id:', rowId);
        } else {
          throw new Error('更新失败');
        }
      } else {
        // 新增模式：插入新账单
        rowId = await db.insertTransaction(transaction);
        console.info('[AddTransactionVM] 插入完成, rowId:', rowId);
        
        if (rowId <= 0) {
          throw new Error('插入失败: rowId=' + rowId);
        }
      }
      
      // 清空表单
      this.resetForm();
      
      console.info('[AddTransactionVM] 保存成功');
      return rowId;
    } catch (error) {
      console.error('[AddTransactionVM] save error:', error);
      throw error instanceof Error ? error : new Error('保存失败');
    }
  }

  /**
   * 备注变更（防抖 AI 推荐）
   */
  onNoteChanged(text: string): void {
    this.note = text;
    
    // 清除之前的定时器
    if (this.debounceTimer !== 0) {
      clearTimeout(this.debounceTimer);
    }
    
    // 500ms 防抖
    this.debounceTimer = setTimeout(() => {
      this.checkAIRecommend();
    }, 500);
  }

  /**
   * 检查 AI 推荐
   */
  private async checkAIRecommend(): Promise<void> {
    if (!this.note || this.note.trim().length === 0) {
      this.showAIRecommend = false;
      this.aiResult = null;
      return;
    }
    
    // 只对支出类型进行 AI 推荐
    if (this.type !== 0) {
      return;
    }
    
    const result = KeywordClassifier.classify(this.note);
    
    if (result.confidence !== 'none' && result.categoryName) {
      // 查找匹配的分类
      const matchedCategory = this.expenseCategories.find(
        (c: Category) => c.name === result.categoryName
      );
      
      if (matchedCategory) {
        this.aiResult = result;
        this.recommendedCategory = matchedCategory;
        this.showAIRecommend = true;
      }
    }
  }

  /**
   * 接受 AI 推荐
   */
  acceptAIRecommend(): void {
    if (this.recommendedCategory) {
      this.selectedCategoryId = this.recommendedCategory.id;
    }
    this.showAIRecommend = false;
  }

  /**
   * 拒绝 AI 推荐
   */
  rejectAIRecommend(): void {
    this.showAIRecommend = false;
  }

  /**
   * 重置表单
   */
  resetForm(): void {
    this.amount = '';
    this.note = '';
    this.selectedCategoryId = 0;
    this.date = getCurrentDate();
    this.aiResult = null;
    this.showAIRecommend = false;
    this.recommendedCategory = null;
    this.quickInput = '';
    this.parseResult = null;
    this.showParseCard = false;
    this.showManualForm = false;
    this.editTransactionId = 0;
  }

  /**
   * 切换类型
   */
  switchType(newType: number): void {
    this.type = newType;
    this.selectedCategoryId = 0;
    this.showAIRecommend = false;
  }
}
