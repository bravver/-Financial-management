import { Category } from '../../model/Category';
import { COLORS } from '../../common/constants';

/**
 * 分类选择器网格
 * 4列网格，每格：圆形emoji + 分类名
 */
@ComponentV2
export struct CategoryPicker {
  @Param categories: Category[] = [];
  @Param selectedId: number = 0;
  @Event onSelect: (category: Category) => void = () => {};

  build() {
    if (this.categories.length === 0) {
      // 空状态提示
      Column() {
        Text('暂无分类数据')
          .fontSize(14)
          .fontColor(COLORS.textSecondary);
      }
      .width('100%')
      .height(80)
      .justifyContent(FlexAlign.Center);
    } else {
      Grid() {
        ForEach(this.categories, (category: Category) => {
          GridItem() {
            Column() {
              // 分类图标
              Column() {
                Text(category.icon)
                  .fontSize(18);
              }
              .width(36)
              .height(36)
              .borderRadius(18)
              .backgroundColor(this.selectedId === category.id ? '#E3F2FD' : '#F5F5F5')
              .borderWidth(this.selectedId === category.id ? 2 : 0)
              .borderColor(COLORS.primary)
              .justifyContent(FlexAlign.Center);

              // 分类名
              Text(category.name)
                .fontSize(11)
                .fontColor(this.selectedId === category.id ? COLORS.primary : COLORS.textPrimary)
                .margin({ top: 4 });
            }
            .width('100%')
            .padding({ top: 4, bottom: 4 })
            .onClick(() => {
              console.info('[CategoryPicker] 点击分类: id=' + category.id + ', name=' + category.name);
              this.onSelect(category);
            });
          }
        }, (category: Category) => category.id.toString());
      }
      .columnsTemplate('1fr 1fr 1fr 1fr')
      .rowsGap(4)
      .columnsGap(4)
      .width('100%');
    }
  }
}
