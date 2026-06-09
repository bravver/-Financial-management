/**
 * 预算初始化参数接口
 */
export interface BudgetInit {
  id?: number;
  yearMonth?: string;
  amount?: number;
}

/**
 * 预算数据模型
 * 使用 ArkUI V2 装饰器
 */
@ObservedV2
export class Budget {
  @Trace id: number = 0;
  @Trace yearMonth: string = '';
  @Trace amount: number = 0;

  constructor(init?: BudgetInit) {
    if (init) {
      if (init.id !== undefined) this.id = init.id;
      if (init.yearMonth !== undefined) this.yearMonth = init.yearMonth;
      if (init.amount !== undefined) this.amount = init.amount;
    }
  }
}
