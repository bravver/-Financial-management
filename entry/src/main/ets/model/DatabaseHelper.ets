import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Category, CategoryInit } from './Category';
import { Transaction, TransactionInit } from './Transaction';
import { Budget, BudgetInit } from './Budget';
import { UserManager } from './UserManager';

const DEFAULT_CATEGORIES: CategoryInit[] = [
  { name: '餐饮', icon: '🍚', type: 0, sortOrder: 1, isDefault: 1 },
  { name: '交通', icon: '🚇', type: 0, sortOrder: 2, isDefault: 1 },
  { name: '购物', icon: '🛒', type: 0, sortOrder: 3, isDefault: 1 },
  { name: '娱乐', icon: '🎮', type: 0, sortOrder: 4, isDefault: 1 },
  { name: '学习', icon: '📚', type: 0, sortOrder: 5, isDefault: 1 },
  { name: '居住', icon: '🏠', type: 0, sortOrder: 6, isDefault: 1 },
  { name: '医疗', icon: '💊', type: 0, sortOrder: 7, isDefault: 1 },
  { name: '服饰', icon: '👗', type: 0, sortOrder: 8, isDefault: 1 },
  { name: '日用', icon: '🧴', type: 0, sortOrder: 9, isDefault: 1 },
  { name: '其他', icon: '📦', type: 0, sortOrder: 10, isDefault: 1 },
  { name: '工资', icon: '💰', type: 1, sortOrder: 1, isDefault: 1 },
  { name: '兼职', icon: '💼', type: 1, sortOrder: 2, isDefault: 1 },
  { name: '红包', icon: '🧧', type: 1, sortOrder: 3, isDefault: 1 },
  { name: '其他收入', icon: '📥', type: 1, sortOrder: 4, isDefault: 1 }
];

export class DatabaseHelper {
  private static instance: DatabaseHelper | null = null;
  private rdbStore: relationalStore.RdbStore | null = null;

  private constructor() {}

  public static getInstance(): DatabaseHelper {
    if (!DatabaseHelper.instance) {
      DatabaseHelper.instance = new DatabaseHelper();
    }
    return DatabaseHelper.instance;
  }

  public async init(context: common.UIAbilityContext): Promise<void> {
    try {
      const config: relationalStore.StoreConfig = {
        name: 'Hamous.db',
        securityLevel: relationalStore.SecurityLevel.S1
      };
      this.rdbStore = await relationalStore.getRdbStore(context, config);
      if (this.rdbStore.version === 0) {
        await this.createTables();
        await this.insertDefaultCategories();
        await this.generateMockData();
        this.rdbStore.version = 1;
      } else {
        // 数据库已存在，检查分类数据是否存在
        await this.ensureCategoriesExist();
      }
      console.info('数据库初始化成功');
    } catch (error) {
      console.error('DatabaseHelper init error:', error);
    }
  }

  /**
   * 确保分类数据存在
   */
  private async ensureCategoriesExist(): Promise<void> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const predicates = new relationalStore.RdbPredicates('category');
        predicates.equalTo('user_id', userId);
        const resultSet = await this.rdbStore.query(predicates);
        const hasCategories = resultSet.goToNextRow();
        resultSet.close();

        if (!hasCategories) {
          console.info('[DatabaseHelper] 分类数据为空，插入默认分类');
          await this.insertDefaultCategories();
        }
      }
    } catch (error) {
      console.error('ensureCategoriesExist error:', error);
    }
  }

  private async createTables(): Promise<void> {
    const sqlCategory: string = 'CREATE TABLE IF NOT EXISTS category (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      'user_id TEXT NOT NULL,' +
      'name TEXT NOT NULL,' +
      'icon TEXT,' +
      'type INTEGER,' +
      'sort_order INTEGER,' +
      'is_default INTEGER)';
    const sqlTransaction: string = 'CREATE TABLE IF NOT EXISTS transactions (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      'user_id TEXT NOT NULL,' +
      'amount REAL,' +
      'type INTEGER,' +
      'category_id INTEGER,' +
      'note TEXT,' +
      'date TEXT,' +
      'created_at TEXT,' +
      'FOREIGN KEY (category_id) REFERENCES category(id))';
    const sqlBudget: string = 'CREATE TABLE IF NOT EXISTS budget (' +
      'id INTEGER PRIMARY KEY AUTOINCREMENT,' +
      'user_id TEXT NOT NULL,' +
      'year_month TEXT UNIQUE,' +
      'amount REAL)';
    try {
      if (this.rdbStore) {
        await this.rdbStore.executeSql(sqlCategory);
        await this.rdbStore.executeSql(sqlTransaction);
        await this.rdbStore.executeSql(sqlBudget);
      }
    } catch (error) {
      console.error('createTables error:', error);
    }
  }

  private async insertDefaultCategories(): Promise<void> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        for (const category of DEFAULT_CATEGORIES) {
          const valueBucket: relationalStore.ValuesBucket = {
            user_id: userId,
            name: category.name as string,
            icon: category.icon as string,
            type: category.type as number,
            sort_order: category.sortOrder as number,
            is_default: category.isDefault as number
          };
          await this.rdbStore.insert('category', valueBucket);
        }
      }
    } catch (error) {
      console.error('insertDefaultCategories error:', error);
    }
  }

  private async generateMockData(): Promise<void> {
    try {
      if (!this.rdbStore) {
        return;
      }
      const predicates = new relationalStore.RdbPredicates('transactions');
      const resultSet = await this.rdbStore.query(predicates);
      const hasData = resultSet.goToNextRow();
      resultSet.close();

      if (hasData) {
        console.info('已有账单数据，跳过生成模拟数据');
        return;
      }

      const categories = await this.getAllCategories();
      const expenseCategories = categories.filter((c: Category) => c.type === 0);
      const incomeCategories = categories.filter((c: Category) => c.type === 1);

      const notesByCategory: Map<string, string[]> = new Map([
        ['餐饮', ['食堂午饭', '外卖晚餐', '早餐店', '下午茶', '夜宵', '朋友聚餐', '公司团建']],
        ['交通', ['地铁通勤', '公交出行', '打车', '共享单车', '加油', '停车费', '高速费']],
        ['购物', ['淘宝买书', '京东购物', '超市买菜', '便利店', '网购日用品', '数码产品', '家电']],
        ['娱乐', ['电影票', 'KTV', '游戏充值', '演唱会', '景点门票', '密室逃脱', '桌游']],
        ['学习', ['买书', '网课', '培训班', '考试报名', '学习资料', '文具用品', '打印复印']],
        ['居住', ['房租', '水电费', '物业费', '燃气费', '网费', '维修费', '家具']],
        ['医疗', ['挂号费', '买药', '体检', '治疗费', '保健品', '牙科', '眼科检查']],
        ['服饰', ['买衣服', '鞋子', '包包', '配饰', '洗衣费', '干洗', '网购衣服']],
        ['日用', ['洗发水', '牙膏牙刷', '纸巾', '清洁用品', '护肤品', '化妆品', '毛巾']],
        ['其他', ['杂项支出', '礼物', '红包', '捐款', '其他费用', '维修', '服务费']],
        ['工资', ['本月工资', '绩效奖金', '年终奖', '加班费', '补贴', '津贴', '提成']],
        ['兼职', ['兼职收入', '外快', '稿费', '咨询费', '技术服务', '代购收入', '私活']],
        ['红包', ['微信红包', '支付宝红包', '生日红包', '节日红包', '群红包', '转账', '返现']],
        ['其他收入', ['理财收益', '利息收入', '退款', '报销', '返利', '中奖', '其他']]
      ]);

      const now = new Date();
      const currentYear = now.getFullYear();
      const currentMonth = now.getMonth();
      const currentDay = now.getDate();

      const transactions: TransactionInit[] = [];

      for (let i = 0; i < 50; i++) {
        const day = Math.floor(Math.random() * currentDay) + 1;
        const date = new Date(currentYear, currentMonth, day);
        const dateStr = `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}-${String(date.getDate()).padStart(2, '0')}`;
        const isExpense = Math.random() < 0.85;
        const type = isExpense ? 0 : 1;
        const categoryList = isExpense ? expenseCategories : incomeCategories;
        const category = categoryList[Math.floor(Math.random() * categoryList.length)];
        const amount = Math.round((Math.random() * 495 + 5) * 100) / 100;
        const notes = notesByCategory.get(category.name) ?? ['其他'];
        const note = notes[Math.floor(Math.random() * notes.length)];
        const createdAt = new Date(currentYear, currentMonth, day,
          Math.floor(Math.random() * 24),
          Math.floor(Math.random() * 60),
          Math.floor(Math.random() * 60));

        transactions.push({
          id: 0,
          amount: amount,
          type: type,
          categoryId: category.id ?? 0,
          note: note,
          date: dateStr,
          createdAt: createdAt.toISOString()
        });
      }

      const userId = UserManager.getInstance().getUserId();
      for (const txn of transactions) {
        const valueBucket: relationalStore.ValuesBucket = {
          user_id: userId,
          amount: txn.amount ?? 0,
          type: txn.type ?? 0,
          category_id: txn.categoryId ?? 0,
          note: txn.note ?? '',
          date: txn.date ?? '',
          created_at: txn.createdAt ?? ''
        };
        await this.rdbStore.insert('transactions', valueBucket);
      }
      console.info('生成模拟数据成功，共 ' + transactions.length + ' 条');
    } catch (error) {
      console.error('generateMockData error:', error);
    }
  }

  public async insertTransaction(transaction: Transaction): Promise<number> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const valueBucket: relationalStore.ValuesBucket = {
          user_id: userId,
          amount: transaction.amount,
          type: transaction.type,
          category_id: transaction.categoryId,
          note: transaction.note,
          date: transaction.date,
          created_at: transaction.createdAt
        };
        const rowId = await this.rdbStore.insert('transactions', valueBucket);
        return rowId;
      }
      return -1;
    } catch (error) {
      console.error('insertTransaction error:', error);
      return -1;
    }
  }

  public async getAllTransactions(): Promise<Transaction[]> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const predicates = new relationalStore.RdbPredicates('transactions');
        predicates.equalTo('user_id', userId);
        predicates.orderByDesc('date').orderByDesc('created_at');
        const resultSet = await this.rdbStore.query(predicates);
        const transactions: Transaction[] = [];
        while (resultSet.goToNextRow()) {
          const init: TransactionInit = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            amount: resultSet.getDouble(resultSet.getColumnIndex('amount')),
            type: resultSet.getLong(resultSet.getColumnIndex('type')),
            categoryId: resultSet.getLong(resultSet.getColumnIndex('category_id')),
            note: resultSet.getString(resultSet.getColumnIndex('note')),
            date: resultSet.getString(resultSet.getColumnIndex('date')),
            createdAt: resultSet.getString(resultSet.getColumnIndex('created_at'))
          };
          transactions.push(new Transaction(init));
        }
        resultSet.close();
        return transactions;
      }
      return [];
    } catch (error) {
      console.error('getAllTransactions error:', error);
      return [];
    }
  }

  public async getTransactionsByDateRange(startDate: string, endDate: string): Promise<Transaction[]> {
    try {
      if (this.rdbStore) {
        const predicates = new relationalStore.RdbPredicates('transactions');
        predicates.greaterThanOrEqualTo('date', startDate);
        predicates.lessThanOrEqualTo('date', endDate);
        predicates.orderByDesc('date').orderByDesc('created_at');
        const resultSet = await this.rdbStore.query(predicates);
        const transactions: Transaction[] = [];
        while (resultSet.goToNextRow()) {
          const init: TransactionInit = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            amount: resultSet.getDouble(resultSet.getColumnIndex('amount')),
            type: resultSet.getLong(resultSet.getColumnIndex('type')),
            categoryId: resultSet.getLong(resultSet.getColumnIndex('category_id')),
            note: resultSet.getString(resultSet.getColumnIndex('note')),
            date: resultSet.getString(resultSet.getColumnIndex('date')),
            createdAt: resultSet.getString(resultSet.getColumnIndex('created_at'))
          };
          transactions.push(new Transaction(init));
        }
        resultSet.close();
        return transactions;
      }
      return [];
    } catch (error) {
      console.error('getTransactionsByDateRange error:', error);
      return [];
    }
  }

  public async getTransactionsByMonth(yearMonth: string): Promise<Transaction[]> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const predicates = new relationalStore.RdbPredicates('transactions');
        predicates.equalTo('user_id', userId);
        predicates.greaterThanOrEqualTo('date', yearMonth + '-01');
        predicates.lessThanOrEqualTo('date', yearMonth + '-31');
        predicates.orderByDesc('date').orderByDesc('created_at');
        const resultSet = await this.rdbStore.query(predicates);
        const transactions: Transaction[] = [];
        while (resultSet.goToNextRow()) {
          const init: TransactionInit = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            amount: resultSet.getDouble(resultSet.getColumnIndex('amount')),
            type: resultSet.getLong(resultSet.getColumnIndex('type')),
            categoryId: resultSet.getLong(resultSet.getColumnIndex('category_id')),
            note: resultSet.getString(resultSet.getColumnIndex('note')),
            date: resultSet.getString(resultSet.getColumnIndex('date')),
            createdAt: resultSet.getString(resultSet.getColumnIndex('created_at'))
          };
          transactions.push(new Transaction(init));
        }
        resultSet.close();
        return transactions;
      }
      return [];
    } catch (error) {
      console.error('getTransactionsByMonth error:', error);
      return [];
    }
  }

  public async getTransactionsByCategory(yearMonth: string, categoryId: number): Promise<Transaction[]> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const predicates = new relationalStore.RdbPredicates('transactions');
        predicates.equalTo('user_id', userId);
        predicates.greaterThanOrEqualTo('date', yearMonth + '-01');
        predicates.lessThanOrEqualTo('date', yearMonth + '-31');
        predicates.equalTo('category_id', categoryId);
        predicates.orderByDesc('date').orderByDesc('created_at');
        const resultSet = await this.rdbStore.query(predicates);
        const transactions: Transaction[] = [];
        while (resultSet.goToNextRow()) {
          const init: TransactionInit = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            amount: resultSet.getDouble(resultSet.getColumnIndex('amount')),
            type: resultSet.getLong(resultSet.getColumnIndex('type')),
            categoryId: resultSet.getLong(resultSet.getColumnIndex('category_id')),
            note: resultSet.getString(resultSet.getColumnIndex('note')),
            date: resultSet.getString(resultSet.getColumnIndex('date')),
            createdAt: resultSet.getString(resultSet.getColumnIndex('created_at'))
          };
          transactions.push(new Transaction(init));
        }
        resultSet.close();
        return transactions;
      }
      return [];
    } catch (error) {
      console.error('getTransactionsByCategory error:', error);
      return [];
    }
  }

  public async updateTransaction(id: number, values: Transaction): Promise<boolean> {
    try {
      if (this.rdbStore) {
        const valueBucket: relationalStore.ValuesBucket = {
          amount: values.amount,
          type: values.type,
          category_id: values.categoryId,
          note: values.note,
          date: values.date,
          created_at: values.createdAt
        };
        const predicates = new relationalStore.RdbPredicates('transactions');
        predicates.equalTo('id', id);
        const changedRows = await this.rdbStore.update(valueBucket, predicates);
        return changedRows > 0;
      }
      return false;
    } catch (error) {
      console.error('updateTransaction error:', error);
      return false;
    }
  }

  public async deleteTransaction(id: number): Promise<boolean> {
    try {
      if (this.rdbStore) {
        const predicates = new relationalStore.RdbPredicates('transactions');
        predicates.equalTo('id', id);
        const deletedRows = await this.rdbStore.delete(predicates);
        return deletedRows > 0;
      }
      return false;
    } catch (error) {
      console.error('deleteTransaction error:', error);
      return false;
    }
  }

  public async getTransactionById(id: number): Promise<Transaction | null> {
    try {
      if (this.rdbStore) {
        const predicates = new relationalStore.RdbPredicates('transactions');
        predicates.equalTo('id', id);
        const resultSet = await this.rdbStore.query(predicates);
        let transaction: Transaction | null = null;
        if (resultSet.goToNextRow()) {
          const init: TransactionInit = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            amount: resultSet.getDouble(resultSet.getColumnIndex('amount')),
            type: resultSet.getLong(resultSet.getColumnIndex('type')),
            categoryId: resultSet.getLong(resultSet.getColumnIndex('category_id')),
            note: resultSet.getString(resultSet.getColumnIndex('note')),
            date: resultSet.getString(resultSet.getColumnIndex('date')),
            createdAt: resultSet.getString(resultSet.getColumnIndex('created_at'))
          };
          transaction = new Transaction(init);
        }
        resultSet.close();
        return transaction;
      }
      return null;
    } catch (error) {
      console.error('getTransactionById error:', error);
      return null;
    }
  }

  public async getAllCategories(type?: number): Promise<Category[]> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const predicates = new relationalStore.RdbPredicates('category');
        predicates.equalTo('user_id', userId);
        if (type !== undefined) {
          predicates.equalTo('type', type);
        }
        predicates.orderByAsc('sort_order');
        const resultSet = await this.rdbStore.query(predicates);
        const categories: Category[] = [];
        while (resultSet.goToNextRow()) {
          const init: CategoryInit = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            name: resultSet.getString(resultSet.getColumnIndex('name')),
            icon: resultSet.getString(resultSet.getColumnIndex('icon')),
            type: resultSet.getLong(resultSet.getColumnIndex('type')),
            sortOrder: resultSet.getLong(resultSet.getColumnIndex('sort_order')),
            isDefault: resultSet.getLong(resultSet.getColumnIndex('is_default'))
          };
          categories.push(new Category(init));
        }
        resultSet.close();
        return categories;
      }
      return [];
    } catch (error) {
      console.error('getAllCategories error:', error);
      return [];
    }
  }

  public async addCustomCategory(name: string, icon: string, type: number): Promise<number> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const predicates = new relationalStore.RdbPredicates('category');
        predicates.equalTo('user_id', userId);
        predicates.equalTo('type', type);
        predicates.orderByDesc('sort_order');
        const resultSet = await this.rdbStore.query(predicates);
        let maxSortOrder = 0;
        if (resultSet.goToNextRow()) {
          maxSortOrder = resultSet.getLong(resultSet.getColumnIndex('sort_order'));
        }
        resultSet.close();
        const valueBucket: relationalStore.ValuesBucket = {
          user_id: userId,
          name: name,
          icon: icon,
          type: type,
          sort_order: maxSortOrder + 1,
          is_default: 0
        };
        return await this.rdbStore.insert('category', valueBucket);
      }
      return -1;
    } catch (error) {
      console.error('addCustomCategory error:', error);
      return -1;
    }
  }

  public async getCategoryById(id: number): Promise<Category | null> {
    try {
      if (this.rdbStore) {
        const predicates = new relationalStore.RdbPredicates('category');
        predicates.equalTo('id', id);
        const resultSet = await this.rdbStore.query(predicates);
        let category: Category | null = null;
        if (resultSet.goToNextRow()) {
          const init: CategoryInit = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            name: resultSet.getString(resultSet.getColumnIndex('name')),
            icon: resultSet.getString(resultSet.getColumnIndex('icon')),
            type: resultSet.getLong(resultSet.getColumnIndex('type')),
            sortOrder: resultSet.getLong(resultSet.getColumnIndex('sort_order')),
            isDefault: resultSet.getLong(resultSet.getColumnIndex('is_default'))
          };
          category = new Category(init);
        }
        resultSet.close();
        return category;
      }
      return null;
    } catch (error) {
      console.error('getCategoryById error:', error);
      return null;
    }
  }

  public async deleteCategory(id: number): Promise<number> {
    try {
      if (!this.rdbStore) {
        return -1;
      }
      const category = await this.getCategoryById(id);
      if (!category) {
        return -1;
      }
      if (category.isDefault === 1) {
        return 1;
      }
      const txnPredicates = new relationalStore.RdbPredicates('transactions');
      txnPredicates.equalTo('category_id', id);
      const txnResultSet = await this.rdbStore.query(txnPredicates);
      const hasTransactions = txnResultSet.goToNextRow();
      txnResultSet.close();
      if (hasTransactions) {
        return 2;
      }
      const deletePredicates = new relationalStore.RdbPredicates('category');
      deletePredicates.equalTo('id', id);
      const deletedRows = await this.rdbStore.delete(deletePredicates);
      return deletedRows > 0 ? 0 : -1;
    } catch (error) {
      console.error('deleteCategory error:', error);
      return -1;
    }
  }

  public async getBudget(yearMonth: string): Promise<Budget | null> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const predicates = new relationalStore.RdbPredicates('budget');
        predicates.equalTo('user_id', userId);
        predicates.equalTo('year_month', yearMonth);
        const resultSet = await this.rdbStore.query(predicates);
        let budget: Budget | null = null;
        if (resultSet.goToNextRow()) {
          const init: BudgetInit = {
            id: resultSet.getLong(resultSet.getColumnIndex('id')),
            yearMonth: resultSet.getString(resultSet.getColumnIndex('year_month')),
            amount: resultSet.getDouble(resultSet.getColumnIndex('amount'))
          };
          budget = new Budget(init);
        }
        resultSet.close();
        return budget;
      }
      return null;
    } catch (error) {
      console.error('getBudget error:', error);
      return null;
    }
  }

  public async setBudget(yearMonth: string, amount: number): Promise<boolean> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const existingBudget = await this.getBudget(yearMonth);
        if (existingBudget) {
          const valueBucket: relationalStore.ValuesBucket = { amount: amount };
          const predicates = new relationalStore.RdbPredicates('budget');
          predicates.equalTo('user_id', userId);
          predicates.equalTo('year_month', yearMonth);
          const changedRows = await this.rdbStore.update(valueBucket, predicates);
          return changedRows > 0;
        } else {
          const valueBucket: relationalStore.ValuesBucket = {
            user_id: userId,
            year_month: yearMonth,
            amount: amount
          };
          await this.rdbStore.insert('budget', valueBucket);
          return true;
        }
      }
      return false;
    } catch (error) {
      console.error('setBudget error:', error);
      return false;
    }
  }

  public async getCategoryMonthlyExpense(yearMonth: string, categoryId: number): Promise<number> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const predicates = new relationalStore.RdbPredicates('transactions');
        predicates.equalTo('user_id', userId);
        predicates.equalTo('category_id', categoryId);
        predicates.equalTo('type', 0);
        predicates.greaterThanOrEqualTo('date', yearMonth + '-01');
        predicates.lessThanOrEqualTo('date', yearMonth + '-31');
        const resultSet = await this.rdbStore.query(predicates);
        let total = 0;
        while (resultSet.goToNextRow()) {
          total += resultSet.getDouble(resultSet.getColumnIndex('amount'));
        }
        resultSet.close();
        return Math.round(total * 100) / 100;
      }
      return 0;
    } catch (error) {
      console.error('getCategoryMonthlyExpense error:', error);
      return 0;
    }
  }

  public async getMonthlyTotalExpense(yearMonth: string): Promise<number> {
    try {
      if (this.rdbStore) {
        const userId = UserManager.getInstance().getUserId();
        const predicates = new relationalStore.RdbPredicates('transactions');
        predicates.equalTo('user_id', userId);
        predicates.equalTo('type', 0);
        predicates.greaterThanOrEqualTo('date', yearMonth + '-01');
        predicates.lessThanOrEqualTo('date', yearMonth + '-31');
        const resultSet = await this.rdbStore.query(predicates);
        let total = 0;
        while (resultSet.goToNextRow()) {
          total += resultSet.getDouble(resultSet.getColumnIndex('amount'));
        }
        resultSet.close();
        return Math.round(total * 100) / 100;
      }
      return 0;
    } catch (error) {
      console.error('getMonthlyTotalExpense error:', error);
      return 0;
    }
  }
}
