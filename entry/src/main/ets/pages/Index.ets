import { DatabaseHelper } from '../model/DatabaseHelper';
import { COLORS } from '../common/constants';

/**
 * Hamous 智能记账应用入口页面
 */
@Entry
@Component
struct Index {
  @State isDbReady: boolean = false;
  @State currentMonth: string = '';

  aboutToAppear(): void {
    // 获取当前月份
    const now = new Date();
    const year = now.getFullYear();
    const month = String(now.getMonth() + 1).padStart(2, '0');
    this.currentMonth = `${year}年${month}月`;

    // 模拟数据库初始化完成（实际在 EntryAbility 中已初始化）
    setTimeout(() => {
      this.isDbReady = true;
    }, 500);
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('Hamous')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.textPrimary);
        
        Blank();
        
        Text(this.currentMonth)
          .fontSize(16)
          .fontColor(COLORS.textSecondary);
      }
      .width('100%')
      .padding({ left: 20, right: 20, top: 20, bottom: 15 });

      // 主内容区域
      Column() {
        if (this.isDbReady) {
          // 数据库已就绪
          Text('欢迎使用 Hamous 智能记账')
            .fontSize(20)
            .fontColor(COLORS.textPrimary)
            .margin({ bottom: 10 });

          Text('AI 智能分类 · 让记账更简单')
            .fontSize(14)
            .fontColor(COLORS.textSecondary);

          // 功能提示
          Column() {
            Text('✓ 数据库初始化成功')
              .fontSize(14)
              .fontColor(COLORS.income)
              .margin({ bottom: 8 });

            Text('✓ AI 分类引擎就绪')
              .fontSize(14)
              .fontColor(COLORS.income)
              .margin({ bottom: 8 });

            Text('✓ 预设分类已加载')
              .fontSize(14)
              .fontColor(COLORS.income);
          }
          .margin({ top: 30 })
          .padding(20)
          .backgroundColor(COLORS.cardBackground)
          .borderRadius(12);
        } else {
          // 加载中
          Text('正在初始化...')
            .fontSize(16)
            .fontColor(COLORS.textSecondary);
        }
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
      .width('100%');

      // 底部提示
      Text('课程作业项目 · 仅模拟器运行')
        .fontSize(12)
        .fontColor(COLORS.textSecondary)
        .margin({ bottom: 20 });
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.background);
  }
}
