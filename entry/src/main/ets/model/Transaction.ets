/**
 * 交易记录初始化参数接口
 */
export interface TransactionInit {
  id?: number;
  amount?: number;
  type?: number;
  categoryId?: number;
  note?: string;
  date?: string;
  createdAt?: string;
  categoryName?: string;
  categoryIcon?: string;
}

/**
 * 交易记录数据模型
 * 普通类，配合 @State 数组使用实现响应式更新
 */
export class Transaction {
  id: number = 0;
  amount: number = 0;
  type: number = 0;
  categoryId: number = 0;
  note: string = '';
  date: string = '';
  createdAt: string = '';
  categoryName?: string;
  categoryIcon?: string;

  constructor(init?: TransactionInit) {
    if (init) {
      if (init.id !== undefined) this.id = init.id;
      if (init.amount !== undefined) this.amount = init.amount;
      if (init.type !== undefined) this.type = init.type;
      if (init.categoryId !== undefined) this.categoryId = init.categoryId;
      if (init.note !== undefined) this.note = init.note;
      if (init.date !== undefined) this.date = init.date;
      if (init.createdAt !== undefined) this.createdAt = init.createdAt;
      if (init.categoryName !== undefined) this.categoryName = init.categoryName;
      if (init.categoryIcon !== undefined) this.categoryIcon = init.categoryIcon;
    }
  }

  get formattedAmount(): string {
    if (this.type === 0) {
      return `-¥${this.amount.toFixed(2)}`;
    } else {
      return `+¥${this.amount.toFixed(2)}`;
    }
  }
}
