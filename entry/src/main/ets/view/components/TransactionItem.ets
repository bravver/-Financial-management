import { Transaction } from '../../model/Transaction';
import { COLORS } from '../../common/constants';

/**
 * 账单列表单项
 * 左侧：分类emoji图标
 * 中间：分类名 + 日期 + 备注
 * 右侧：金额数字
 */
@Component
export struct TransactionItem {
  @Prop item: Transaction = new Transaction();
  onTap?: () => void;

  build() {
    Row() {
      // 左侧：分类图标
      Column() {
        Text(this.item.categoryIcon ?? '📦')
          .fontSize(20);
      }
      .width(36)
      .height(36)
      .borderRadius(18)
      .backgroundColor('#F5F5F5')
      .justifyContent(FlexAlign.Center);

      // 中间：分类名 + 日期 + 备注
      Column() {
        Text(this.item.categoryName ?? '未分类')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.textPrimary);

        Row() {
          Text(this.item.date)
            .fontSize(12)
            .fontColor(COLORS.textSecondary);

          if (this.item.note && this.item.note.length > 0) {
            Text(' · ')
              .fontSize(12)
              .fontColor(COLORS.textSecondary);

            Text(this.item.note)
              .fontSize(12)
              .fontColor(COLORS.textSecondary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis });
          }
        }
        .width('100%')
        .margin({ top: 4 });
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 });

      // 右侧：金额
      Text(this.item.formattedAmount)
        .fontSize(16)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.item.type === 0 ? COLORS.expense : COLORS.income)
        .fontFamily('monospace');
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 12, bottom: 12 })
    .backgroundColor(COLORS.cardBackground)
    .borderRadius(16)
    .shadow({ radius: 8, color: 'rgba(0, 0, 0, 0.08)', offsetY: 2 })
    .onClick(() => {
      if (this.onTap) {
        this.onTap();
      }
    });
  }
}
