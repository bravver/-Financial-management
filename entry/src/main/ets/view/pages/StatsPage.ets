import { StatsViewModel } from '../../viewmodel/StatsViewModel';
import { PieChart } from '../components/PieChart';
import { LineChart } from '../components/LineChart';
import { COLORS } from '../../common/constants';
import { getCurrentMonth } from '../../common/utils';
import { InsightReport } from '../../ai/InsightGenerator';

/**
 * 统计页
 */
@Entry
@ComponentV2
struct StatsPage {
  @Local viewModel: StatsViewModel = new StatsViewModel();

  aboutToAppear(): void {
    this.viewModel.loadData(getCurrentMonth());
  }

  build() {
    Column() {
      // 标题栏
      this.TitleBar();

      // 主内容
      Scroll() {
        Column() {
          // 月度总览
          this.MonthOverview();

          // 饼图区域
          this.PieChartSection();

          // 折线图区域
          this.LineChartSection();

          // AI 消费洞察
          if (this.viewModel.insightReport) {
            this.InsightSection();
          }
        }
        .width('100%');
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off);
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.background);
  }

  @Builder
  TitleBar() {
    Row() {
      // 左箭头
      Column() {
        Text('‹')
          .fontSize(28)
          .fontColor(COLORS.textPrimary)
          .fontWeight(FontWeight.Bold);
      }
      .width(50)
      .height(44)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.viewModel.changeMonth(-1);
      });

      // 月份文字
      Text(this.viewModel.getMonthDisplayText())
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLORS.textPrimary)
        .layoutWeight(1)
        .textAlign(TextAlign.Center);

      // 右箭头
      Column() {
        Text('›')
          .fontSize(28)
          .fontColor(COLORS.textPrimary)
          .fontWeight(FontWeight.Bold);
      }
      .width(50)
      .height(44)
      .justifyContent(FlexAlign.Center)
      .onClick(() => {
        this.viewModel.changeMonth(1);
      });
    }
    .width('100%')
    .padding({ top: 12, bottom: 8 });
  }

  @Builder
  MonthOverview() {
    Row() {
      // 本月支出
      Column() {
        Text('本月支出')
          .fontSize(14)
          .fontColor(COLORS.textSecondary)
          .margin({ bottom: 8 });

        Text('¥' + this.viewModel.totalExpense.toFixed(2))
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.expense);
      }
      .layoutWeight(1);

      // 分隔线
      Divider()
        .vertical(true)
        .height(60)
        .color(COLORS.border);

      // 本月收入
      Column() {
        Text('本月收入')
          .fontSize(14)
          .fontColor(COLORS.textSecondary)
          .margin({ bottom: 8 });

        Text('¥' + this.viewModel.totalIncome.toFixed(2))
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.income);
      }
      .layoutWeight(1);
    }
    .width('100%')
    .padding(20)
    .backgroundColor(COLORS.cardBackground)
    .borderRadius(16)
    .margin({ left: 16, right: 16, top: 16 });
  }

  @Builder
  PieChartSection() {
    Column() {
      Row() {
        Text('支出分布')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.textPrimary);
      }
      .width('100%')
      .margin({ bottom: 16 });

      if (this.viewModel.pieData.length > 0) {
        PieChart({ elements: this.viewModel.pieData });
      } else {
        Column() {
          Text('暂无支出数据')
            .fontSize(16)
            .fontColor(COLORS.textSecondary);
        }
        .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center);
      }
    }
    .width('100%')
    .padding(20)
    .backgroundColor(COLORS.cardBackground)
    .borderRadius(16)
    .margin({ left: 16, right: 16, top: 16 });
  }

  @Builder
  LineChartSection() {
    Column() {
      Row() {
        Text('每日支出趋势')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.textPrimary);
      }
      .width('100%')
      .margin({ bottom: 16 });

      if (this.viewModel.dailyData.some((v: number) => v > 0)) {
        LineChart({
          data: this.viewModel.dailyData,
          monthDays: this.viewModel.getMonthDays()
        });
      } else {
        Column() {
          Text('暂无支出数据')
            .fontSize(16)
            .fontColor(COLORS.textSecondary);
        }
        .width('100%')
        .height(200)
        .justifyContent(FlexAlign.Center);
      }
    }
    .width('100%')
    .padding(20)
    .backgroundColor(COLORS.cardBackground)
    .borderRadius(16)
    .margin({ left: 16, right: 16, top: 16 });
  }

  @Builder
  InsightSection() {
    Column() {
      // 标题
      Row() {
        Text('💡')
          .fontSize(20)
          .margin({ right: 8 });

        Text('AI 消费洞察')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.textPrimary);
      }
      .width('100%')
      .margin({ bottom: 16 });

      // 报告内容
      if (this.viewModel.insightReport) {
        // 整体概况
        this.InsightParagraph(this.viewModel.insightReport.overview, COLORS.primary);

        // 最大占比
        if (this.viewModel.insightReport.topCategories) {
          Divider().margin({ top: 12, bottom: 12 });
          this.InsightParagraph(this.viewModel.insightReport.topCategories, COLORS.primary);
        }

        // 节约亮点
        if (this.viewModel.insightReport.savingHighlights) {
          Divider().margin({ top: 12, bottom: 12 });
          this.InsightParagraph(this.viewModel.insightReport.savingHighlights, COLORS.income);
        }

        // 超标警告
        if (this.viewModel.insightReport.spendingAlerts) {
          Divider().margin({ top: 12, bottom: 12 });
          this.InsightParagraph(this.viewModel.insightReport.spendingAlerts, COLORS.expense);
        }

        // 高频消费
        if (this.viewModel.insightReport.topKeywords) {
          Divider().margin({ top: 12, bottom: 12 });
          this.InsightParagraph(this.viewModel.insightReport.topKeywords, COLORS.primary);
        }

        // 最大单笔
        if (this.viewModel.insightReport.biggestExpense) {
          Divider().margin({ top: 12, bottom: 12 });
          this.InsightParagraph(this.viewModel.insightReport.biggestExpense, COLORS.primary);
        }

        // 建议
        Divider().margin({ top: 12, bottom: 12 });
        this.InsightParagraph(this.viewModel.insightReport.suggestion, COLORS.primary);
      }

      // 底部说明
      Text('数据来源：本月账单 | 点击查看详情')
        .fontSize(12)
        .fontColor(COLORS.textSecondary)
        .width('100%')
        .textAlign(TextAlign.Center)
        .margin({ top: 16 });
    }
    .width('100%')
    .padding(20)
    .backgroundColor(COLORS.cardBackground)
    .borderRadius(16)
    .margin({ left: 16, right: 16, top: 16, bottom: 20 });
  }

  @Builder
  InsightParagraph(text: string, dotColor: string) {
    Row() {
      // 彩色圆点
      Column()
        .width(6)
        .height(6)
        .borderRadius(3)
        .backgroundColor(dotColor)
        .margin({ right: 8, top: 6 });

      Text(text)
        .fontSize(14)
        .fontColor(COLORS.textPrimary)
        .layoutWeight(1);
    }
    .width('100%')
    .alignItems(VerticalAlign.Top);
  }
}

export { StatsPage };
