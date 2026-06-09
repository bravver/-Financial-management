import { Category } from '../../model/Category';
import { COLORS } from '../../common/constants';

/**
 * AI 推荐分类弹出面板
 * 底部弹出，显示推荐分类和置信度
 */
@ComponentV2
export struct AIRecommendPopup {
  @Param category: Category = new Category();
  @Param matchedKeywords: string[] = [];
  @Param confidence: string = 'medium';
  @Param isVisible: boolean = false;
  @Event onAccept: () => void = () => {};
  @Event onReject: () => void = () => {};

  build() {
    Column() {
      // 顶部蓝色横条指示器
      Column() {
        Row()
          .width(40)
          .height(4)
          .borderRadius(2)
          .backgroundColor('#E0E0E0');
      }
      .width('100%')
      .padding({ top: 12, bottom: 8 });

      // 标题栏
      Row() {
        Text('💡 AI 推荐分类')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.textPrimary);

        Blank();

        // 关闭按钮
        Column() {
          Text('×')
            .fontSize(24)
            .fontColor(COLORS.textSecondary);
        }
        .width(32)
        .height(32)
        .justifyContent(FlexAlign.Center)
        .onClick(() => {
          this.onReject();
        });
      }
      .width('100%')
      .padding({ left: 20, right: 16, bottom: 16 });

      Divider().color(COLORS.border);

      // 内容区域
      Column() {
        // 推荐分类大图标 + 名称
        Column() {
          Column() {
            Text(this.category.icon)
              .fontSize(36);
          }
          .width(80)
          .height(80)
          .borderRadius(40)
          .backgroundColor('#F5F5F5')
          .justifyContent(FlexAlign.Center);

          Text(this.category.name)
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLORS.textPrimary)
            .margin({ top: 12 });
        }
        .margin({ top: 24 });

        // 置信度标签
        Row() {
          Text(this.confidence === 'high' ? '高置信度' : '中置信度')
            .fontSize(14)
            .fontColor(this.confidence === 'high' ? '#2E7D32' : '#F57C00');
        }
        .padding({ left: 16, right: 16, top: 6, bottom: 6 })
        .backgroundColor(this.confidence === 'high' ? '#E8F5E9' : '#FFF3E0')
        .borderRadius(16)
        .margin({ top: 12 });

        // 匹配关键词展示
        if (this.matchedKeywords.length > 0) {
          Column() {
            Text('匹配关键词：')
              .fontSize(12)
              .fontColor(COLORS.textSecondary)
              .margin({ bottom: 8 });

            Flex({ wrap: FlexWrap.Wrap }) {
              ForEach(this.matchedKeywords, (keyword: string) => {
                Text(keyword)
                  .fontSize(12)
                  .fontColor(COLORS.primary)
                  .backgroundColor('#E3F2FD')
                  .borderRadius(4)
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                  .margin({ right: 6, bottom: 6 });
              }, (keyword: string) => keyword);
            }
            .width('100%');
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')
          .padding(16)
          .backgroundColor('#FAFAFA')
          .borderRadius(8)
          .margin({ top: 16 });
        }

        // 操作按钮
        Row() {
          // 手动选择按钮
          Button('手动选择')
            .fontSize(16)
            .fontColor(COLORS.textSecondary)
            .backgroundColor('#F5F5F5')
            .borderRadius(8)
            .width('45%')
            .onClick(() => {
              this.onReject();
            });

          // 使用推荐按钮
          Button('使用推荐')
            .fontSize(16)
            .fontColor('#FFFFFF')
            .backgroundColor(COLORS.primary)
            .borderRadius(8)
            .width('45%')
            .onClick(() => {
              this.onAccept();
            });
        }
        .width('100%')
        .justifyContent(FlexAlign.SpaceBetween)
        .margin({ top: 24, bottom: 20 });
      }
      .width('100%')
      .padding({ left: 20, right: 20 });
    }
    .width('100%')
    .backgroundColor(COLORS.cardBackground)
    .borderRadius({ topLeft: 20, topRight: 20 });
  }
}
