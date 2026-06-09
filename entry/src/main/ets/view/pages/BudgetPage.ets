import { router, promptAction } from '@kit.ArkUI';
import { DatabaseHelper } from '../../model/DatabaseHelper';
import { Budget } from '../../model/Budget';
import { Category } from '../../model/Category';
import { COLORS, MONTH_NAMES } from '../../common/constants';
import { getCurrentMonth, getMonthRange } from '../../common/utils';

interface CategorySpending {
  category: Category;
  amount: number;
  percentage: number;
}

@Entry
@Component
struct BudgetPage {
  @State currentMonth: string = getCurrentMonth();
  @State budgetAmount: number = 0;
  @State totalExpense: number = 0;
  @State categorySpending: CategorySpending[] = [];
  @State editAmount: string = '';
  @State isLoading: boolean = true;

  private db: DatabaseHelper = DatabaseHelper.getInstance();

  aboutToAppear(): void {
    this.loadBudgetData();
  }

  private async loadBudgetData(): Promise<void> {
    this.isLoading = true;
    try {
      // 加载预算
      const budget: Budget | null = await this.db.getBudget(this.currentMonth);
      this.budgetAmount = budget?.amount || 0;

      // 计算本月总支出
      const range = getMonthRange(this.currentMonth);
      const categories: Category[] = await this.db.getAllCategories(0);
      let total = 0;
      const spendingList: CategorySpending[] = [];

      for (const cat of categories) {
        const amount = await this.db.getCategoryMonthlyExpense(this.currentMonth, cat.id!);
        if (amount > 0) {
          total += amount;
          spendingList.push({
            category: cat,
            amount: amount,
            percentage: 0 // 稍后计算
          });
        }
      }

      // 按金额降序排列
      spendingList.sort((a, b) => b.amount - a.amount);

      // 计算百分比
      const budgetForCalc = this.budgetAmount > 0 ? this.budgetAmount : total;
      for (const item of spendingList) {
        item.percentage = budgetForCalc > 0 ? Math.round((item.amount / budgetForCalc) * 100) : 0;
      }

      this.totalExpense = Math.round(total * 100) / 100;
      this.categorySpending = spendingList;
    } catch (error) {
      console.error('[BudgetPage] load error:', JSON.stringify(error));
    }
    this.isLoading = false;
  }

  private openSetDialog(): void {
    this.showBudgetDialog();
  }

  private async confirmSetBudget(): Promise<void> {
    const amount = parseFloat(this.editAmount);
    if (isNaN(amount) || amount < 0) {
      promptAction.showToast({ message: '请输入有效金额', duration: 1500 });
      return;
    }
    const success = await this.db.setBudget(this.currentMonth, amount);
    if (success) {
      promptAction.showToast({ message: '预算已设置', duration: 1500 });
      await this.loadBudgetData();
    } else {
      promptAction.showToast({ message: '设置失败，请重试', duration: 1500 });
    }
  }

  private changeMonth(offset: number): void {
    const parts = this.currentMonth.split('-');
    let year = parseInt(parts[0], 10);
    let month = parseInt(parts[1], 10) + offset;
    if (month < 1) {
      month = 12;
      year--;
    } else if (month > 12) {
      month = 1;
      year++;
    }
    this.currentMonth = `${year}-${String(month).padStart(2, '0')}`;
    this.loadBudgetData();
  }

  private getBudgetProgress(): number {
    if (this.budgetAmount <= 0) return 0;
    const ratio = this.totalExpense / this.budgetAmount;
    return Math.min(ratio, 1);
  }

  private getRemainingAmount(): number {
    if (this.budgetAmount <= 0) return 0;
    return Math.max(this.budgetAmount - this.totalExpense, 0);
  }

  private getProgressColor(progress: number): string {
    if (progress < 0.5) return COLORS.income;
    if (progress < 0.8) return '#F0AD4E';
    if (progress < 1.0) return '#E67E22';
    return COLORS.expense;
  }

  build() {
    Column() {
      // 顶部导航栏
      Row() {
        Button({ type: ButtonType.Normal }) {
          Image($r('sys.media.ohos_ic_compnent_titlebar_back'))
            .width(24)
            .height(24)
            .fillColor($r('sys.color.ohos_id_color_titlebar_icon'))
        }
        .width(40)
        .height(40)
        .backgroundColor(Color.Transparent)
        .onClick(() => router.back())

        Text('预算管理')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Blank().width(40)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })

      if (this.isLoading) {
        Column() {
          LoadingProgress()
            .width(40)
            .height(40)
            .color(COLORS.primary)
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column() {
            // ===== 月份选择器 =====
            this.MonthSelector()

            // ===== 预算概览卡片 =====
            this.BudgetOverviewCard()

            // ===== 预算进度条 =====
            if (this.budgetAmount > 0) {
              this.BudgetProgressSection()
            }

            // ===== 分类支出排行 =====
            if (this.categorySpending.length > 0) {
              this.CategoryBreakdown()
            }

            // ===== 未设置预算时的提示 =====
            if (this.budgetAmount <= 0) {
              this.EmptyBudgetHint()
            }
          }
          .width('100%')
          .padding({ bottom: 32 })
        }
        .layoutWeight(1)
        .width('100%')
      }

      // ===== 自定义预算设置弹窗（蒙层+居中卡片） =====
      if (this.dialogVisible) {
        Column() {
          Blank()
          Column() {
            this.BudgetSettingDialog()
          }
          .width('85%')
          .constraintSize({ maxWidth: 400 })
          Blank()
        }
        .width('100%')
        .height('100%')
        .position({ x: 0, y: 0 })
        .backgroundColor('rgba(0, 0, 0, 0.4)')
        .onClick(() => {
          this.dialogVisible = false;
        })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.background)
  }

  @Builder
  MonthSelector() {
    Row() {
      Button({ type: ButtonType.Circle }) {
        Text('◀')
          .fontSize(16)
          .fontColor(COLORS.primary)
      }
      .width(36)
      .height(36)
      .backgroundColor('#E8F0FE')
      .onClick(() => this.changeMonth(-1))

      Column() {
        Text(this.getMonthLabel())
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
        Text(this.currentMonth)
          .fontSize(12)
          .fontColor(COLORS.textSecondary)
          .margin({ top: 2 })
      }
      .layoutWeight(1)

      Button({ type: ButtonType.Circle }) {
        Text('▶')
          .fontSize(16)
          .fontColor(COLORS.primary)
      }
      .width(36)
      .height(36)
      .backgroundColor('#E8F0FE')
      .onClick(() => this.changeMonth(1))
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  BudgetOverviewCard() {
    Column() {
      Row() {
        Text('💰 月度预算')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)

        Blank()

        Button({ type: ButtonType.Normal }) {
          Text(this.budgetAmount > 0 ? '✏️ 修改' : '✏️ 设置')
            .fontSize(13)
            .fontColor(COLORS.primary)
        }
        .height(32)
        .backgroundColor('#E8F0FE')
        .borderRadius(16)
        .padding({ left: 12, right: 12 })
        .onClick(() => this.openSetDialog())
      }
      .width('100%')

      if (this.budgetAmount > 0) {
        Row() {
          Column() {
            Text('¥' + this.budgetAmount.toFixed(2))
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLORS.primary)
              .fontFamily('monospace')
            Text('预算总额')
              .fontSize(12)
              .fontColor(COLORS.textSecondary)
              .margin({ top: 4 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)

          Divider()
            .vertical(true)
            .height(40)
            .color(COLORS.border)

          Column() {
            Text('¥' + this.totalExpense.toFixed(2))
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLORS.expense)
              .fontFamily('monospace')
            Text('已支出')
              .fontSize(12)
              .fontColor(COLORS.textSecondary)
              .margin({ top: 4 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)

          Divider()
            .vertical(true)
            .height(40)
            .color(COLORS.border)

          Column() {
            Text('¥' + this.getRemainingAmount().toFixed(2))
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.getRemainingAmount() > 0 ? COLORS.income : COLORS.expense)
              .fontFamily('monospace')
            Text('剩余')
              .fontSize(12)
              .fontColor(COLORS.textSecondary)
              .margin({ top: 4 })
          }
          .layoutWeight(1)
          .alignItems(HorizontalAlign.Center)
        }
        .width('100%')
        .margin({ top: 16 })
      }
    }
    .width('100%')
    .padding(20)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .margin({ left: 16, right: 16, top: 8 })
    .shadow({ radius: 4, color: 'rgba(0,0,0,0.06)', offsetY: 2 })
  }

  @Builder
  BudgetProgressSection() {
    Column() {
      Row() {
        Text('预算使用进度')
          .fontSize(14)
          .fontWeight(FontWeight.Medium)

        Blank()

        Text(`${Math.round(this.getBudgetProgress() * 100)}%`)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.getProgressColor(this.getBudgetProgress()))
      }
      .width('100%')

      // 进度条
      Stack() {
        // 背景
        Row()
          .width('100%')
          .height(14)
          .borderRadius(7)
          .backgroundColor('#F0F0F0')

        // 进度
        Row()
          .width(`${Math.min(this.getBudgetProgress() * 100, 100)}%`)
          .height(14)
          .borderRadius(7)
          .backgroundColor(this.getProgressColor(this.getBudgetProgress()))
      }
      .width('100%')
      .height(14)
      .margin({ top: 8 })

      // 警告提示
      if (this.getBudgetProgress() >= 1.0) {
        Row() {
          Text('⚠️ 本月预算已超支！')
            .fontSize(13)
            .fontColor(COLORS.expense)
        }
        .width('100%')
        .padding({ top: 8 })
      } else if (this.getBudgetProgress() >= 0.8) {
        Row() {
          Text('⚠️ 预算即将用完，请注意控制支出')
            .fontSize(13)
            .fontColor('#E67E22')
        }
        .width('100%')
        .padding({ top: 8 })
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .margin({ left: 16, right: 16, top: 12 })
    .shadow({ radius: 4, color: 'rgba(0,0,0,0.06)', offsetY: 2 })
  }

  @Builder
  CategoryBreakdown() {
    Column() {
      Row() {
        Text('📊 分类支出明细')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
      }
      .width('100%')
      .margin({ bottom: 12 })

      ForEach(this.categorySpending, (item: CategorySpending, index: number) => {
        Column() {
          Row() {
            Text(item.category.icon)
              .fontSize(22)
              .margin({ right: 10 })

            Column() {
              Text(item.category.name)
                .fontSize(14)
                .fontWeight(FontWeight.Medium)
              Text(this.formatPercent(item.percentage))
                .fontSize(11)
                .fontColor(COLORS.textSecondary)
                .margin({ top: 2 })
            }
            .layoutWeight(1)
            .alignItems(HorizontalAlign.Start)

            Text('¥' + item.amount.toFixed(2))
              .fontSize(15)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLORS.textPrimary)
              .fontFamily('monospace')
          }
          .width('100%')

          // 分类进度条
          Stack() {
            Row()
              .width('100%')
              .height(6)
              .borderRadius(3)
              .backgroundColor('#F0F0F0')

            Row()
              .width(`${Math.min(item.percentage, 100)}%`)
              .height(6)
              .borderRadius(3)
              .backgroundColor(this.getCategoryColor(index))
          }
          .width('100%')
          .height(6)
          .margin({ top: 6 })
        }
        .width('100%')
        .padding({ top: 8, bottom: 8 })

        if (index < this.categorySpending.length - 1) {
          Divider().width('100%').color('#F0F0F0')
        }
      })
    }
    .width('100%')
    .padding(16)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .margin({ left: 16, right: 16, top: 12 })
    .shadow({ radius: 4, color: 'rgba(0,0,0,0.06)', offsetY: 2 })
  }

  @Builder
  EmptyBudgetHint() {
    Column() {
      Text('📋')
        .fontSize(48)
        .margin({ bottom: 12 })

      Text('本月尚未设置预算')
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLORS.textPrimary)

      Text('设置预算可以帮助你更好地管理开支')
        .fontSize(13)
        .fontColor(COLORS.textSecondary)
        .margin({ top: 6 })

      Button('立即设置预算')
        .fontSize(14)
        .fontColor(Color.White)
        .backgroundColor(COLORS.primary)
        .borderRadius(20)
        .height(40)
        .padding({ left: 24, right: 24 })
        .margin({ top: 16 })
        .onClick(() => this.openSetDialog())
    }
    .width('100%')
    .padding(32)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor(Color.White)
    .borderRadius(16)
    .margin({ left: 16, right: 16, top: 12 })
    .shadow({ radius: 4, color: 'rgba(0,0,0,0.06)', offsetY: 2 })
  }

  // ===== 设置预算弹窗 =====
  @State dialogVisible: boolean = false;
  @State dialogAmount: string = '';

  private showBudgetDialog(): void {
    this.dialogAmount = this.budgetAmount > 0 ? String(this.budgetAmount) : '';
    this.dialogVisible = true;
  }

  @Builder
  BudgetSettingDialog() {
    Column() {
      Text(this.budgetAmount > 0 ? '修改预算' : '设置预算')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .margin({ top: 8, bottom: 4 })

      Text(`为 ${this.currentMonth} 设置月度预算`)
        .fontSize(14)
        .fontColor(COLORS.textSecondary)
        .margin({ bottom: 20 })

      TextInput({ placeholder: '请输入预算金额', text: this.dialogAmount })
        .type(InputType.Number)
        .width('100%')
        .height(48)
        .backgroundColor('#F5F5F5')
        .borderRadius(12)
        .padding({ left: 16 })
        .fontSize(16)
        .placeholderColor('#C0C0C0')
        .onChange((value: string) => {
          this.dialogAmount = value;
        })

      Row() {
        Button('取消')
          .fontSize(15)
          .fontColor(COLORS.textSecondary)
          .backgroundColor('#F0F0F0')
          .borderRadius(20)
          .height(40)
          .layoutWeight(1)
          .margin({ right: 8 })
          .onClick(() => {
            this.dialogVisible = false;
          })

        Button('确定')
          .fontSize(15)
          .fontColor(Color.White)
          .backgroundColor(COLORS.primary)
          .borderRadius(20)
          .height(40)
          .layoutWeight(1)
          .margin({ left: 8 })
          .onClick(() => {
            this.editAmount = this.dialogAmount;
            this.dialogVisible = false;
            this.confirmSetBudget();
          })
      }
      .width('100%')
      .margin({ top: 20, bottom: 8 })
    }
    .width('100%')
    .padding(24)
    .backgroundColor(Color.White)
    .borderRadius(20)
  }

  private getMonthLabel(): string {
    const parts = this.currentMonth.split('-');
    const month = parseInt(parts[1], 10);
    return MONTH_NAMES[month - 1] || this.currentMonth;
  }

  private formatPercent(pct: number): string {
    if (this.budgetAmount <= 0) {
      return `占总支出的 ${Math.round((pct * this.budgetAmount > 0 ? 0 : 
        this.totalExpense > 0 ? (this.categorySpending.find(s => s.percentage === pct)?.amount || 0) / this.totalExpense * 100 : 0))}%`;
    }
    return `占预算 ${pct}%`;
  }

  private getCategoryColor(index: number): string {
    const colors: string[] = [
      '#FF6B6B', '#4ECDC4', '#45B7D1', '#96CEB4',
      '#FFEAA7', '#DDA0DD', '#98D8C8', '#F7DC6F',
      '#BB8FCE', '#85C1E9', '#F0AD4E', '#E67E22'
    ];
    return colors[index % colors.length];
  }
}
