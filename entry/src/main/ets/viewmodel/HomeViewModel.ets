import { Transaction, TransactionInit } from '../model/Transaction';
import { Category } from '../model/Category';
import { DatabaseHelper } from '../model/DatabaseHelper';
import { getCurrentMonth, getMonthRange, formatDate } from '../common/utils';

/**
 * 周期账单接口
 */
export interface PeriodicBill {
  categoryName: string;
  categoryIcon: string;
  expectedAmount: number;
  expectedDay: number; // 预计每月几号
  lastOccurrenceDate: string;
  isPaidThisMonth: boolean;
}

/**
 * 首页视图模型（普通类，状态由组件 @Local 管理）
 */
export class HomeViewModel {
  transactions: Transaction[] = [];
  monthlyIncome: number = 0;
  monthlyExpense: number = 0;
  currentMonth: string = getCurrentMonth();
  isLoading: boolean = false;
  periodicBills: PeriodicBill[] = [];

  /**
   * 加载本月账单数据
   */
  async loadData(): Promise<void> {
    try {
      this.isLoading = true;
      console.info('[HomeViewModel] 开始加载数据');
      const db = DatabaseHelper.getInstance();
      
      // 获取本月日期范围
      const range = getMonthRange(this.currentMonth);
      console.info('[HomeViewModel] 当前月份:', this.currentMonth, ', 日期范围:', range.startDate, '-', range.endDate);
      
      // 查询本月账单
      const transactions = await db.getTransactionsByDateRange(range.startDate, range.endDate);
      console.info('[HomeViewModel] 查询到账单数量:', transactions.length);
      
      // 打印每条账单的详细信息
      for (let i = 0; i < Math.min(transactions.length, 5); i++) {
        console.info('[HomeViewModel] 账单[' + i + ']:', JSON.stringify({
          id: transactions[i].id,
          amount: transactions[i].amount,
          type: transactions[i].type,
          categoryId: transactions[i].categoryId,
          date: transactions[i].date,
          note: transactions[i].note
        }));
      }
      
      // 为每条账单联查分类信息
      const enrichedTransactions: Transaction[] = [];
      let totalIncome = 0;
      let totalExpense = 0;
      
      console.info('[HomeViewModel] 开始处理账单，数量:', transactions.length);
      
      for (let i = 0; i < transactions.length; i++) {
        const txn = transactions[i];
        // 查询分类信息
        const category = await db.getCategoryById(txn.categoryId);
        const init: TransactionInit = {
          id: txn.id,
          amount: txn.amount,
          type: txn.type,
          categoryId: txn.categoryId,
          note: txn.note,
          date: txn.date,
          createdAt: txn.createdAt,
          categoryName: category !== null ? category.name : '未分类',
          categoryIcon: category !== null ? category.icon : '📦'
        };
        const enrichedTxn = new Transaction(init);
        enrichedTransactions.push(enrichedTxn);
        
        // 累计收支
        console.info('[HomeViewModel] 账单[' + i + '] type=' + txn.type + ', amount=' + txn.amount);
        if (txn.type === 1) {
          totalIncome += txn.amount;
          console.info('[HomeViewModel] → 累计收入: +', txn.amount, ', 总收入:', totalIncome);
        } else {
          totalExpense += txn.amount;
          console.info('[HomeViewModel] → 累计支出: +', txn.amount, ', 总支出:', totalExpense);
        }
      }
      
      // 按日期倒序排列
      enrichedTransactions.sort((a: Transaction, b: Transaction) => {
        return new Date(b.date).getTime() - new Date(a.date).getTime();
      });
      
      // 关键：先赋值再设置 loading
      this.transactions = enrichedTransactions;
      this.monthlyIncome = totalIncome;
      this.monthlyExpense = totalExpense;
      this.isLoading = false;
      
      console.info('[HomeViewModel] 数据加载完成, transactions.length:', this.transactions.length, 
        ', 收入:', this.monthlyIncome, ', 支出:', this.monthlyExpense);
      
      // 检测周期账单
      await this.detectPeriodicBills();
      
    } catch (error) {
      console.error('[HomeViewModel] loadData error:', error);
      this.isLoading = false;
    }
  }

  /**
   * 检测周期账单
   * 查询最近3个月账单，识别周期性消费
   */
  private async detectPeriodicBills(): Promise<void> {
    try {
      const db = DatabaseHelper.getInstance();
      
      // 获取最近3个月的日期范围
      const now = new Date();
      const threeMonthsAgo = new Date(now.getFullYear(), now.getMonth() - 2, 1);
      const startDate = formatDate(threeMonthsAgo);
      const endDate = formatDate(new Date(now.getFullYear(), now.getMonth() + 1, 0));
      
      // 查询最近3个月账单
      const allTransactions = await db.getTransactionsByDateRange(startDate, endDate);
      const expenseTransactions = allTransactions.filter((t: Transaction) => t.type === 0);
      
      // 按分类分组
      const categoryMap: Map<number, Transaction[]> = new Map();
      for (const txn of expenseTransactions) {
        const list = categoryMap.get(txn.categoryId) ?? [];
        list.push(txn);
        categoryMap.set(txn.categoryId, list);
      }
      
      const periodicBills: PeriodicBill[] = [];
      
      // 检测每个分类是否有周期性
      const categoryEntries = Array.from(categoryMap.entries());
      for (let i = 0; i < categoryEntries.length; i++) {
        const categoryId = categoryEntries[i][0];
        const txns = categoryEntries[i][1];
        if (txns.length < 2) continue; // 至少2笔才可能周期
        
        // 获取分类信息
        const category = await db.getCategoryById(categoryId);
        if (!category) continue;
        
        // 只检测特定分类（房租、话费、网费等居住类）
        if (category.name !== '居住' && category.name !== '房租' && 
            !category.name.includes('租') && !category.name.includes('费')) {
          continue;
        }
        
        // 按月份分组
        const monthlyMap: Map<string, Transaction[]> = new Map();
        for (const txn of txns) {
          const month = txn.date.substring(0, 7);
          const list = monthlyMap.get(month) ?? [];
          list.push(txn);
          monthlyMap.set(month, list);
        }
        
        // 检查是否连续3个月都有
        const months = Array.from(monthlyMap.keys()).sort();
        if (months.length < 2) continue;
        
        // 检查最近几个月是否连续
        const recentMonths = months.slice(-3);
        let isContinuous = true;
        for (let i = 1; i < recentMonths.length; i++) {
          const prev = recentMonths[i - 1];
          const curr = recentMonths[i];
          const prevDate = new Date(prev + '-01');
          const currDate = new Date(curr + '-01');
          const monthDiff = (currDate.getFullYear() - prevDate.getFullYear()) * 12 + 
                           (currDate.getMonth() - prevDate.getMonth());
          if (monthDiff !== 1) {
            isContinuous = false;
            break;
          }
        }
        
        if (!isContinuous) continue;
        
        // 找出每个月的代表性账单（金额相近的）
        const amounts: number[] = [];
        const days: number[] = [];
        
        for (const month of recentMonths) {
          const monthTxns = monthlyMap.get(month) ?? [];
          if (monthTxns.length > 0) {
            // 取该月该分类的最大金额账单
            const maxTxn = monthTxns.reduce((max: Transaction, t: Transaction) => 
              t.amount > max.amount ? t : max, monthTxns[0]);
            amounts.push(maxTxn.amount);
            days.push(parseInt(maxTxn.date.substring(8, 10), 10));
          }
        }
        
        // 检查金额是否相近（±15%波动）
        const avgAmount = amounts.reduce((a, b) => a + b, 0) / amounts.length;
        const isAmountStable = amounts.every((a) => 
          Math.abs(a - avgAmount) / avgAmount <= 0.15
        );
        
        if (!isAmountStable) continue;
        
        // 检查日期是否相近（±3天波动）
        const avgDay = Math.round(days.reduce((a, b) => a + b, 0) / days.length);
        const isDayStable = days.every((d) => Math.abs(d - avgDay) <= 3);
        
        if (!isDayStable) continue;
        
        // 检查本月是否已付
        const currentMonthStr = this.currentMonth;
        const thisMonthTxns = monthlyMap.get(currentMonthStr) ?? [];
        const isPaidThisMonth = thisMonthTxns.length > 0;
        
        // 找出最近一次出现日期
        const lastTxn = txns.reduce((max: Transaction, t: Transaction) => 
          t.date > max.date ? t : max, txns[0]);
        
        periodicBills.push({
          categoryName: category.name,
          categoryIcon: category.icon,
          expectedAmount: Math.round(avgAmount),
          expectedDay: avgDay,
          lastOccurrenceDate: lastTxn.date,
          isPaidThisMonth
        });
      }
      
      // 按预计日期排序，未付的优先
      periodicBills.sort((a: PeriodicBill, b: PeriodicBill) => {
        if (a.isPaidThisMonth !== b.isPaidThisMonth) {
          return a.isPaidThisMonth ? 1 : -1;
        }
        return a.expectedDay - b.expectedDay;
      });
      
      // 最多保留2条
      this.periodicBills = periodicBills.slice(0, 2);
      
    } catch (error) {
      console.error('[HomeViewModel] detectPeriodicBills error:', error);
    }
  }

  /**
   * 刷新数据（页面返回时调用）
   */
  async refresh(): Promise<void> {
    await this.loadData();
  }

  /**
   * 删除账单
   */
  async deleteTransaction(id: number): Promise<void> {
    try {
      const db = DatabaseHelper.getInstance();
      await db.deleteTransaction(id);
      await this.refresh();
    } catch (error) {
      console.error('HomeViewModel deleteTransaction error:', error);
    }
  }
}
