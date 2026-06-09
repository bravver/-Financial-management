import { COLORS } from '../../common/constants';

/**
 * 本月收支汇总卡片
 * 水平三等分：收入(绿)、支出(红)、结余(蓝)
 * 使用 @Component + @Prop 确保响应式更新稳定可靠
 */
@Component
export struct SummaryCard {
  @Prop monthlyIncome: number = 0;
  @Prop monthlyExpense: number = 0;

  aboutToAppear(): void {
    console.info('[SummaryCard] aboutToAppear, income:', this.monthlyIncome, ', expense:', this.monthlyExpense);
  }

  aboutToUpdate(): void {
    console.info('[SummaryCard] aboutToUpdate, income:', this.monthlyIncome, ', expense:', this.monthlyExpense);
  }

  build() {
    Column() {
      Row() {
        // 本月收入（空值保护）
        this.StatColumn('¥' + (this.monthlyIncome ?? 0).toFixed(2), '本月收入', COLORS.income);

        // 分隔线
        Divider()
          .vertical(true)
          .height(40)
          .color(COLORS.border);

        // 本月支出（空值保护）
        this.StatColumn('¥' + (this.monthlyExpense ?? 0).toFixed(2), '本月支出', COLORS.expense);

        // 分隔线
        Divider()
          .vertical(true)
          .height(40)
          .color(COLORS.border);

        // 结余（空值保护）
        this.StatColumn('¥' + ((this.monthlyIncome ?? 0) - (this.monthlyExpense ?? 0)).toFixed(2), '结余', COLORS.primary);
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
      .padding(16);
    }
    .width('100%')
    .backgroundColor(COLORS.cardBackground)
    .borderRadius(16)
    .shadow({ radius: 8, color: 'rgba(0, 0, 0, 0.08)', offsetY: 2 })
    .margin({ left: 16, right: 16, top: 16 });
  }

  @Builder
  StatColumn(amount: string, label: string, color: string) {
    Column() {
      Text(amount)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
        .fontFamily('monospace');

      Text(label)
        .fontSize(12)
        .fontColor(COLORS.textSecondary)
        .margin({ top: 4 });
    }
    .layoutWeight(1);
  }
}
