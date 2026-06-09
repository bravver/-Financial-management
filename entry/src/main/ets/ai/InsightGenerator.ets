import { Transaction } from '../model/Transaction';
import { Category } from '../model/Category';

/**
 * 洞察报告接口
 */
export interface InsightReport {
  overview: string;           // 整体概况
  topCategories: string;      // 最大占比段
  savingHighlights: string;   // 节约亮点
  spendingAlerts: string;     // 超标警告
  topKeywords: string;        // 高频消费
  biggestExpense: string;     // 最大单笔
  suggestion: string;         // AI建议
}

/**
 * 分类统计接口
 */
interface CategoryStats {
  categoryId: number;
  categoryName: string;
  totalAmount: number;
  count: number;
  percentage: number;
  lastMonthAmount: number;
  changePercent: number; // 环比变化百分比
}

/**
 * 消费洞察生成器
 * 基于规则引擎生成文字分析报告
 */
export class InsightGenerator {
  /**
   * 生成洞察报告
   */
  static generate(
    transactions: Transaction[],
    lastMonthTransactions: Transaction[],
    categories: Category[]
  ): InsightReport {
    // 计算本月统计
    const thisMonthExpense = transactions
      .filter((t: Transaction) => t.type === 0)
      .reduce((sum: number, t: Transaction) => sum + t.amount, 0);
    
    const thisMonthIncome = transactions
      .filter((t: Transaction) => t.type === 1)
      .reduce((sum: number, t: Transaction) => sum + t.amount, 0);
    
    const lastMonthExpense = lastMonthTransactions
      .filter((t: Transaction) => t.type === 0)
      .reduce((sum: number, t: Transaction) => sum + t.amount, 0);

    // 计算各分类统计
    const categoryStats = InsightGenerator.calculateCategoryStats(
      transactions,
      lastMonthTransactions,
      categories,
      thisMonthExpense
    );

    // 找出最高单笔消费
    const biggestExpense = InsightGenerator.findBiggestExpense(transactions);

    // 统计高频关键词
    const topKeywords = InsightGenerator.findTopKeywords(transactions);

    // 生成各段落
    const overview = InsightGenerator.generateOverview(thisMonthExpense, thisMonthIncome, lastMonthExpense);
    const topCategories = InsightGenerator.generateTopCategories(categoryStats);
    const savingHighlights = InsightGenerator.generateSavingHighlights(categoryStats);
    const spendingAlerts = InsightGenerator.generateSpendingAlerts(categoryStats);
    const biggestExpenseText = InsightGenerator.generateBiggestExpenseText(biggestExpense);
    const topKeywordsText = InsightGenerator.generateTopKeywordsText(topKeywords);
    const suggestion = InsightGenerator.generateSuggestion(categoryStats, thisMonthExpense, biggestExpense);

    return {
      overview,
      topCategories,
      savingHighlights,
      spendingAlerts,
      topKeywords: topKeywordsText,
      biggestExpense: biggestExpenseText,
      suggestion
    };
  }

  /**
   * 计算各分类统计
   */
  private static calculateCategoryStats(
    transactions: Transaction[],
    lastMonthTransactions: Transaction[],
    categories: Category[],
    totalExpense: number
  ): CategoryStats[] {
    const stats: CategoryStats[] = [];
    const expenseTransactions = transactions.filter((t: Transaction) => t.type === 0);
    const lastMonthExpenseTransactions = lastMonthTransactions.filter((t: Transaction) => t.type === 0);

    for (const category of categories) {
      if (category.type !== 0) continue; // 只统计支出分类

      const thisMonthAmount = expenseTransactions
        .filter((t: Transaction) => t.categoryId === category.id)
        .reduce((sum: number, t: Transaction) => sum + t.amount, 0);

      const count = expenseTransactions.filter((t: Transaction) => t.categoryId === category.id).length;

      const lastMonthAmount = lastMonthExpenseTransactions
        .filter((t: Transaction) => t.categoryId === category.id)
        .reduce((sum: number, t: Transaction) => sum + t.amount, 0);

      if (thisMonthAmount > 0) {
        const percentage = totalExpense > 0 ? (thisMonthAmount / totalExpense) * 100 : 0;
        const changePercent = lastMonthAmount > 0 
          ? ((thisMonthAmount - lastMonthAmount) / lastMonthAmount) * 100 
          : (thisMonthAmount > 0 ? 100 : 0);

        stats.push({
          categoryId: category.id,
          categoryName: category.name,
          totalAmount: thisMonthAmount,
          count,
          percentage,
          lastMonthAmount,
          changePercent
        });
      }
    }

    // 按金额降序排列
    stats.sort((a: CategoryStats, b: CategoryStats) => b.totalAmount - a.totalAmount);
    return stats;
  }

  /**
   * 找出最高单笔消费
   */
  private static findBiggestExpense(transactions: Transaction[]): Transaction | null {
    const expenseTransactions = transactions.filter((t: Transaction) => t.type === 0);
    if (expenseTransactions.length === 0) return null;

    return expenseTransactions.reduce((max: Transaction | null, t: Transaction) => 
      (max === null || t.amount > max.amount) ? t : max, null);
  }

  /**
   * 统计高频关键词
   */
  private static findTopKeywords(transactions: Transaction[]): Map<string, number> {
    const keywordCount: Map<string, number> = new Map();
    const expenseTransactions = transactions.filter((t: Transaction) => t.type === 0);

    for (const txn of expenseTransactions) {
      if (!txn.note || txn.note.length === 0) continue;
      
      // 简单分词：按空格和常见标点分割
      const words = txn.note.split(/[\s,，。.!！?？、]+/);
      for (const word of words) {
        if (word.length >= 2 && word.length <= 6) { // 只统计2-6字的词
          const count = keywordCount.get(word) ?? 0;
          keywordCount.set(word, count + 1);
        }
      }
    }

    // 过滤出现次数>=2的关键词，按次数降序排列
    const filteredKeywords: Map<string, number> = new Map();
    const sortedEntries = Array.from(keywordCount.entries())
      .filter((entry: [string, number]) => entry[1] >= 2)
      .sort((a: [string, number], b: [string, number]) => b[1] - a[1]);

    for (const entry of sortedEntries) {
      filteredKeywords.set(entry[0], entry[1]);
    }

    return filteredKeywords;
  }

  /**
   * 生成整体概况
   */
  private static generateOverview(
    thisMonthExpense: number,
    thisMonthIncome: number,
    lastMonthExpense: number
  ): string {
    const balance = thisMonthIncome - thisMonthExpense;
    let text = `本月总支出 ¥${thisMonthExpense.toFixed(0)}，收入 ¥${thisMonthIncome.toFixed(0)}，`;

    if (balance >= 0) {
      text += `结余 ¥${balance.toFixed(0)}。`;
    } else {
      text += `超支 ¥${Math.abs(balance).toFixed(0)}。`;
    }

    if (lastMonthExpense > 0) {
      const changePercent = ((thisMonthExpense - lastMonthExpense) / lastMonthExpense) * 100;
      if (Math.abs(changePercent) < 5) {
        text += `与上月基本持平。`;
      } else if (changePercent > 0) {
        text += `较上月增加 ${changePercent.toFixed(0)}%。`;
      } else {
        text += `较上月减少 ${Math.abs(changePercent).toFixed(0)}%。`;
      }
    }

    return text;
  }

  /**
   * 生成最大占比段
   */
  private static generateTopCategories(stats: CategoryStats[]): string {
    if (stats.length === 0) {
      return '本月暂无支出记录。';
    }

    const top3 = stats.slice(0, 3);
    let text = '支出占比前三位：';
    
    for (let i = 0; i < top3.length; i++) {
      const s = top3[i];
      text += `${s.categoryName}(${s.percentage.toFixed(0)}%，${s.count}笔)`;
      if (i < top3.length - 1) text += '、';
    }
    text += '。';

    return text;
  }

  /**
   * 生成节约亮点
   */
  private static generateSavingHighlights(stats: CategoryStats[]): string {
    // 找出环比下降最多的分类
    const decreased = stats
      .filter((s: CategoryStats) => s.changePercent < -10 && s.lastMonthAmount > 0)
      .sort((a: CategoryStats, b: CategoryStats) => a.changePercent - b.changePercent);

    if (decreased.length === 0) {
      return '';
    }

    const top = decreased[0];
    const savedAmount = top.lastMonthAmount - top.totalAmount;
    return `👍 ${top.categoryName}支出较上月减少 ${Math.abs(top.changePercent).toFixed(0)}%，约省 ¥${savedAmount.toFixed(0)}。`;
  }

  /**
   * 生成超标警告
   */
  private static generateSpendingAlerts(stats: CategoryStats[]): string {
    // 找出环比上升最多的分类
    const increased = stats
      .filter((s: CategoryStats) => s.changePercent > 20 && s.lastMonthAmount > 0)
      .sort((a: CategoryStats, b: CategoryStats) => b.changePercent - a.changePercent);

    if (increased.length === 0) {
      return '';
    }

    const top = increased[0];
    const extraAmount = top.totalAmount - top.lastMonthAmount;
    return `⚠️ ${top.categoryName}支出较上月增加 ${top.changePercent.toFixed(0)}%，多支出 ¥${extraAmount.toFixed(0)}。`;
  }

  /**
   * 生成高频消费文本
   */
  private static generateTopKeywordsText(keywords: Map<string, number>): string {
    if (keywords.size === 0) {
      return '';
    }

    const topKeywords = Array.from(keywords.entries()).slice(0, 5);
    let text = '高频消费：';
    
    for (let i = 0; i < topKeywords.length; i++) {
      const entry = topKeywords[i];
      const word = entry[0];
      const count = entry[1];
      text += `"${word}"${count}次`;
      if (i < topKeywords.length - 1) text += '、';
    }
    text += '。';

    return text;
  }

  /**
   * 生成最大单笔文本
   */
  private static generateBiggestExpenseText(txn: Transaction | null): string {
    if (txn === null) {
      return '';
    }

    const note = txn.note && txn.note.length > 0 ? txn.note : '无备注';
    return `单笔最高：¥${txn.amount.toFixed(0)}（${note}，${txn.date}）`;
  }

  /**
   * 生成建议
   */
  private static generateSuggestion(
    stats: CategoryStats[],
    totalExpense: number,
    biggestExpense: Transaction | null
  ): string {
    if (stats.length === 0 || totalExpense === 0) {
      return '开始记录你的第一笔账单吧！';
    }

    // 找出餐饮/外卖相关分类
    const diningCategory = stats.find((s: CategoryStats) => 
      s.categoryName === '餐饮' || s.categoryName.includes('餐') || s.categoryName.includes('外卖')
    );

    if (diningCategory && diningCategory.percentage > 40) {
      const suggestedSaving = diningCategory.totalAmount * 0.3;
      return `💡 餐饮占比偏高(${diningCategory.percentage.toFixed(0)}%)，减少外卖频率约可省 ¥${suggestedSaving.toFixed(0)}/月。`;
    }

    // 找出购物相关分类
    const shoppingCategory = stats.find((s: CategoryStats) => 
      s.categoryName === '购物' || s.categoryName.includes('购')
    );

    if (shoppingCategory && shoppingCategory.percentage > 30) {
      return `💡 购物支出较多，建议区分必需品和非必需品，理性消费。`;
    }

    // 通用建议
    if (biggestExpense && biggestExpense.amount > totalExpense * 0.3) {
      return `💡 单笔大额支出占比较高，建议做好大额消费规划。`;
    }

    return `💡 消费结构较为均衡，继续保持良好的记账习惯！`;
  }
}
