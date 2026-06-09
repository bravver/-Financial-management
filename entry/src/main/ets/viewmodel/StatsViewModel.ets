import { Transaction } from '../model/Transaction';
import { Category } from '../model/Category';
import { DatabaseHelper } from '../model/DatabaseHelper';
import { PieChartElement } from '../view/components/PieChart';
import { getCurrentMonth, getMonthRange, getDaysInMonth } from '../common/utils';
import { CATEGORY_COLORS } from '../common/constants';
import { InsightGenerator, InsightReport } from '../ai/InsightGenerator';

/**
 * 统计页视图模型
 */
@ObservedV2
export class StatsViewModel {
  @Trace currentYearMonth: string = getCurrentMonth();
  @Trace totalExpense: number = 0;
  @Trace totalIncome: number = 0;
  @Trace pieData: PieChartElement[] = [];
  @Trace dailyData: number[] = [];
  @Trace isLoading: boolean = false;
  @Trace insightReport: InsightReport | null = null;
  @Trace allCategories: Category[] = [];

  /**
   * 加载指定月份数据
   */
  async loadData(yearMonth: string): Promise<void> {
    try {
      this.isLoading = true;
      this.currentYearMonth = yearMonth;
      
      const db = DatabaseHelper.getInstance();
      
      // 获取所有分类
      this.allCategories = await db.getAllCategories();
      
      // 获取月份日期范围
      const range = getMonthRange(yearMonth);
      const daysInMonth = getDaysInMonth(yearMonth);
      
      // 查询该月所有账单
      const transactions = await db.getTransactionsByDateRange(range.startDate, range.endDate);
      
      // 查询上月账单（用于环比分析）
      const lastMonthTransactions = await this.getLastMonthTransactions(yearMonth);
      
      // 计算总支出和收入
      let totalExp = 0;
      let totalInc = 0;
      
      // 按分类聚合支出
      const categoryExpenseMap: Map<number, number> = new Map();
      
      // 按日聚合支出
      const dailyExpenses: number[] = new Array(daysInMonth).fill(0);
      
      for (let i = 0; i < transactions.length; i++) {
        const txn = transactions[i];
        
        if (txn.type === 1) {
          // 收入
          totalInc += txn.amount;
        } else {
          // 支出
          totalExp += txn.amount;
          
          // 按分类聚合
          const currentCategoryTotal = categoryExpenseMap.get(txn.categoryId) ?? 0;
          categoryExpenseMap.set(txn.categoryId, currentCategoryTotal + txn.amount);
          
          // 按日聚合
          const day = parseInt(txn.date.substring(8, 10), 10);
          if (day >= 1 && day <= daysInMonth) {
            dailyExpenses[day - 1] += txn.amount;
          }
        }
      }
      
      this.totalExpense = totalExp;
      this.totalIncome = totalInc;
      this.dailyData = dailyExpenses;
      
      // 构建饼图数据
      const pieElements: PieChartElement[] = [];
      const categoryIds = Array.from(categoryExpenseMap.keys());
      
      for (let i = 0; i < categoryIds.length; i++) {
        const categoryId = categoryIds[i];
        const amount = categoryExpenseMap.get(categoryId) ?? 0;
        
        // 获取分类信息
        const category = await db.getCategoryById(categoryId);
        if (category) {
          const colorIndex = i % CATEGORY_COLORS.length;
          pieElements.push(new PieChartElement(amount, CATEGORY_COLORS[colorIndex], category.name));
        }
      }
      
      // 按金额降序排列
      pieElements.sort((a: PieChartElement, b: PieChartElement) => b.value - a.value);
      
      this.pieData = pieElements;
      
      // 生成洞察报告
      this.insightReport = InsightGenerator.generate(
        transactions,
        lastMonthTransactions,
        this.allCategories
      );
      
      this.isLoading = false;
    } catch (error) {
      console.error('StatsViewModel loadData error:', error);
      this.isLoading = false;
    }
  }

  /**
   * 获取上月账单
   */
  private async getLastMonthTransactions(yearMonth: string): Promise<Transaction[]> {
    const parts = yearMonth.split('-');
    let year = parseInt(parts[0], 10);
    let month = parseInt(parts[1], 10);
    
    month--;
    if (month < 1) {
      month = 12;
      year--;
    }
    
    const lastYearMonth = `${year}-${String(month).padStart(2, '0')}`;
    const range = getMonthRange(lastYearMonth);
    
    const db = DatabaseHelper.getInstance();
    return await db.getTransactionsByDateRange(range.startDate, range.endDate);
  }

  /**
   * 切换月份
   * @param delta 正数为下个月，负数为上个月
   */
  async changeMonth(delta: number): Promise<void> {
    const parts = this.currentYearMonth.split('-');
    let year = parseInt(parts[0], 10);
    let month = parseInt(parts[1], 10);
    
    month += delta;
    
    if (month > 12) {
      month = 1;
      year++;
    } else if (month < 1) {
      month = 12;
      year--;
    }
    
    const newYearMonth = `${year}-${String(month).padStart(2, '0')}`;
    await this.loadData(newYearMonth);
  }

  /**
   * 获取当月天数
   */
  getMonthDays(): number {
    return getDaysInMonth(this.currentYearMonth);
  }

  /**
   * 获取月份显示文字
   */
  getMonthDisplayText(): string {
    const parts = this.currentYearMonth.split('-');
    const year = parts[0];
    const month = parseInt(parts[1], 10);
    return `${year}年${month}月`;
  }
}
