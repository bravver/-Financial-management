import { HomeViewModel, PeriodicBill } from '../../viewmodel/HomeViewModel';
import { Transaction } from '../../model/Transaction';
import { TransactionItem } from '../components/TransactionItem';
import { COLORS } from '../../common/constants';
import { router, promptAction } from '@kit.ArkUI';
import { UserManager } from '../../model/UserManager';
import { SpeechRecognizerManager } from '../../viewmodel/SpeechRecognizerManager';
import { AddTransactionVM } from '../../viewmodel/AddTransactionVM';
import { Category } from '../../model/Category';
import { DatabaseHelper } from '../../model/DatabaseHelper';
import { getCurrentDate } from '../../common/utils';

/**
 * 首页
 * 使用 @Component + @State 确保响应式更新稳定可靠
 */
@Entry
@Component
struct HomePage {
  // ViewModel（纯逻辑，不含响应式装饰器）
  private viewModel: HomeViewModel = new HomeViewModel();
  @State activeTab: number = 0;
  @State monthlyIncome: number = 0;
  @State monthlyExpense: number = 0;
  @State transactions: Transaction[] = [];
  @State periodicBills: PeriodicBill[] = [];
  @State isLoading: boolean = false;
  // 刷新计数器，用于强制触发UI更新
  @State refreshCounter: number = 0;
  @Provide('navPathStack') navPathStack: NavPathStack = new NavPathStack();

  // 快速语音记账相关
  private speechManager: SpeechRecognizerManager = SpeechRecognizerManager.getInstance();
  private quickAddVM: AddTransactionVM = new AddTransactionVM();
  @State isVoiceListening: boolean = false;
  @State showQuickAddMenu: boolean = false;
  @State voiceText: string = '';

  aboutToAppear(): void {
    console.info('[HomePage] aboutToAppear');
    this.loadDataWithLog();
  }

  // 页面显示时刷新数据
  onPageShow(): void {
    console.info('[HomePage] onPageShow 触发刷新');
    // 强制触发刷新
    this.refreshCounter++;
    this.loadDataWithLog();
  }

  /**
   * 加载数据并同步到 @Local 属性
   */
  private async loadDataWithLog(): Promise<void> {
    console.info('[HomePage] 开始加载数据, refreshCounter:', this.refreshCounter);
    this.isLoading = true;
    
    await this.viewModel.refresh();
    
    console.info('[HomePage] viewModel.refresh() 完成');
    console.info('[HomePage] viewModel.monthlyIncome:', this.viewModel.monthlyIncome);
    console.info('[HomePage] viewModel.monthlyExpense:', this.viewModel.monthlyExpense);
    console.info('[HomePage] viewModel.transactions.length:', this.viewModel.transactions.length);
    
    // 关键：将所有 ViewModel 数据同步到组件级 @State 属性
    // 使用显式赋值确保触发UI更新
    const newIncome = this.viewModel.monthlyIncome;
    const newExpense = this.viewModel.monthlyExpense;
    const newTransactions = [...this.viewModel.transactions];
    const newPeriodicBills = [...this.viewModel.periodicBills];
    
    console.info('[HomePage] 准备更新状态: newIncome=', newIncome, ', newExpense=', newExpense);
    
    // 批量更新状态
    this.monthlyIncome = newIncome;
    this.monthlyExpense = newExpense;
    this.transactions = newTransactions;
    this.periodicBills = newPeriodicBills;
    this.isLoading = false;
    
    console.info('[HomePage] 数据加载完成, transactions:', this.transactions.length,
      ', income:', this.monthlyIncome, ', expense:', this.monthlyExpense,
      ', refreshCounter:', this.refreshCounter);
  }

  build() {
    Column() {
      // 标题栏
      this.TitleBar();

      // 主内容区域
      Column() {
        // 汇总卡片 - 直接使用 @Builder 确保响应式更新
        this.SummaryCardBuilder();

        // 周期账单提醒卡片
        if (this.periodicBills.length > 0) {
          this.PeriodicBillsCard();
        }

        // 最近账单标题
        Row() {
          Text('最近账单')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLORS.textPrimary);

          Blank();

          Text(`共${this.transactions.length}笔`)
            .fontSize(14)
            .fontColor(COLORS.textSecondary);
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 16, bottom: 12 });

        // 账单列表
        if (this.transactions.length > 0) {
          Refresh({ refreshing: $$this.isLoading }) {
            List() {
              ForEach(this.transactions, (item: Transaction) => {
                ListItem() {
                  TransactionItem({
                    item: item,
                    onTap: () => {
                      router.pushUrl({
                        url: 'view/pages/AddTransactionPage',
                        params: { transactionId: item.id }
                      });
                    }
                  });
                }
                .margin({ bottom: 12 })
                .swipeAction({ end: this.DeleteButton(item.id) });
              }, (item: Transaction) => `${item.id}_${item.date}`);
            }
            .width('100%')
            .layoutWeight(1)
            .padding({ left: 16, right: 16 })
            .scrollBar(BarState.Off);
          }
          .width('100%')
          .layoutWeight(1)
          .onRefreshing(async () => {
            console.info('[HomePage] 下拉刷新触发');
            await this.loadDataWithLog();
          });
        } else {
          // 空状态
          Column() {
            Text('📭')
              .fontSize(64)
              .margin({ bottom: 16 });

            Text('还没有账单')
              .fontSize(18)
              .fontWeight(FontWeight.Medium)
              .fontColor(COLORS.textPrimary)
              .margin({ bottom: 8 });

            Text('记一笔吧')
              .fontSize(14)
              .fontColor(COLORS.textSecondary);
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center);
        }
      }
      .layoutWeight(1);

      // 底部 Tab 栏
      this.TabBar();

      // FAB 按钮
      this.FABButton();
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.background);
  }

  @Builder
  SummaryCardBuilder() {
    Column() {
      Row() {
        // 本月收入
        Column() {
          Text('¥' + this.monthlyIncome.toFixed(2))
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLORS.income)
            .fontFamily('monospace');

          Text('本月收入')
            .fontSize(12)
            .fontColor(COLORS.textSecondary)
            .margin({ top: 4 });
        }
        .layoutWeight(1);

        // 分隔线
        Divider()
          .vertical(true)
          .height(40)
          .color(COLORS.border);

        // 本月支出
        Column() {
          Text('¥' + this.monthlyExpense.toFixed(2))
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLORS.expense)
            .fontFamily('monospace');

          Text('本月支出')
            .fontSize(12)
            .fontColor(COLORS.textSecondary)
            .margin({ top: 4 });
        }
        .layoutWeight(1);

        // 分隔线
        Divider()
          .vertical(true)
          .height(40)
          .color(COLORS.border);

        // 结余
        Column() {
          Text('¥' + (this.monthlyIncome - this.monthlyExpense).toFixed(2))
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLORS.primary)
            .fontFamily('monospace');

          Text('结余')
            .fontSize(12)
            .fontColor(COLORS.textSecondary)
            .margin({ top: 4 });
        }
        .layoutWeight(1);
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
  TitleBar() {
    Row() {
      Text('Hamous')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLORS.textPrimary);

      Blank();
      
      // 用户头像入口
      Button({ type: ButtonType.Circle }) {
        SymbolGlyph($r('sys.symbol.person'))
          .fontSize(22)
          .fontColor([COLORS.textPrimary])
      }
      .width(36)
      .height(36)
      .backgroundColor('#F0F0F0')
      .onClick(() => {
        // 检查是否已登录
        if (UserManager.getInstance().isAuthenticated()) {
          // 已登录，跳转到用户信息页面
          router.pushUrl({
            url: 'view/pages/UserProfilePage'
          });
        } else {
          // 未登录，跳转到登录页面
          router.pushUrl({
            url: 'view/pages/LoginPage'
          });
        }
      });
    }
    .width('100%')
    .padding({ left: 16, right: 16, top: 16, bottom: 12 });
  }

  @Builder
  PeriodicBillsCard() {
    Column() {
      // 标题
      Row() {
        Text('⏰')
          .fontSize(16)
          .margin({ right: 6 });

        Text('周期账单提醒')
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.textPrimary);
      }
      .width('100%')
      .margin({ bottom: 12 });

      // 周期账单列表
      ForEach(this.periodicBills, (bill: PeriodicBill, index: number) => {
        Row() {
          // 图标
          Text(bill.categoryIcon)
            .fontSize(24)
            .margin({ right: 12 });

          // 内容
          Column() {
            Text(`每月${bill.expectedDay}号附近 预计 ¥${bill.expectedAmount}`)
              .fontSize(14)
              .fontColor(COLORS.textPrimary);

            Text(bill.categoryName)
              .fontSize(12)
              .fontColor(COLORS.textSecondary)
              .margin({ top: 2 });
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1);

          // 状态标签
          if (bill.isPaidThisMonth) {
            Text('本月已付')
              .fontSize(12)
              .fontColor('#FFFFFF')
              .backgroundColor(COLORS.income)
              .borderRadius(4)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 });
          } else {
            Text('待支付')
              .fontSize(12)
              .fontColor('#FFFFFF')
              .backgroundColor(COLORS.expense)
              .borderRadius(4)
              .padding({ left: 8, right: 8, top: 4, bottom: 4 });
          }
        }
        .width('100%')
        .padding({ top: 8, bottom: 8 });

        // 分隔线
        if (index < this.periodicBills.length - 1) {
          Divider().margin({ top: 4, bottom: 4 });
        }
      }, (bill: PeriodicBill) => bill.categoryName);
    }
    .width('100%')
    .padding(16)
    .backgroundColor('#E8F4FD')
    .borderRadius(16)
    .margin({ left: 16, right: 16, top: 12 });
  }

  @Builder
  TabBar() {
    Row() {
      this.TabItem('首页', '🏠', 0);
      this.TabItem('统计', '📊', 1);
      this.TabItem('我的', '👤', 2);
    }
    .width('100%')
    .height(60)
    .backgroundColor(COLORS.cardBackground)
    .border({ width: { top: 1 }, color: COLORS.border });
  }

  @Builder
  TabItem(label: string, icon: string, index: number) {
    Column() {
      Text(icon)
        .fontSize(24);

      Text(label)
        .fontSize(12)
        .fontColor(this.activeTab === index ? COLORS.primary : COLORS.textSecondary)
        .margin({ top: 4 });
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .clickEffect({ level: ClickEffectLevel.LIGHT })
    .onClick(() => {
      if (index === 1) {
        router.pushUrl({ url: 'view/pages/StatsPage' });
      } else if (index === 2) {
        router.pushUrl({ url: 'view/pages/CategoryManagePage' });
      }
      this.activeTab = index;
    });
  }

  @Builder
  FABButton() {
    // 快速添加菜单
    if (this.showQuickAddMenu) {
      Column() {
        // 语音记账选项
        this.QuickMenuItem('🎤 语音记账', () => {
          this.showQuickAddMenu = false;
          this.startQuickVoiceAdd();
        });

        // 手动添加选项
        this.QuickMenuItem('✏️ 手动添加', () => {
          this.showQuickAddMenu = false;
          router.pushUrl({ url: 'view/pages/AddTransactionPage' });
        });
      }
      .backgroundColor(COLORS.cardBackground)
      .borderRadius(12)
      .shadow({ radius: 10, color: 'rgba(0,0,0,0.15)', offsetX: 0, offsetY: 4 })
      .padding(8)
      .position({ x: '55%', y: '70%' })
      .zIndex(100);
    }

    // 悬浮按钮
    Column() {
      if (this.isVoiceListening) {
        LoadingProgress()
          .width(24)
          .height(24)
          .color('#FFFFFF');
      } else {
        Text('+')
          .fontSize(28)
          .fontColor('#FFFFFF')
          .fontWeight(FontWeight.Bold);
      }
    }
    .width(56)
    .height(56)
    .borderRadius(28)
    .backgroundColor(this.isVoiceListening ? COLORS.expense : COLORS.primary)
    .justifyContent(FlexAlign.Center)
    .position({ x: '80%', y: '85%' })
    .shadow({ radius: 8, color: 'rgba(74, 144, 217, 0.4)', offsetX: 0, offsetY: 4 })
    .clickEffect({ level: ClickEffectLevel.LIGHT })
    .onClick(() => {
      if (this.isVoiceListening) {
        // 正在录音，停止
        this.speechManager.stopListening();
        this.isVoiceListening = false;
      } else {
        // 显示快速添加菜单
        this.showQuickAddMenu = !this.showQuickAddMenu;
      }
    });
  }

  @Builder
  QuickMenuItem(text: string, action: () => void) {
    Row() {
      Text(text)
        .fontSize(16)
        .fontColor(COLORS.textPrimary);
    }
    .width('100%')
    .height(48)
    .padding({ left: 16, right: 16 })
    .borderRadius(8)
    .clickEffect({ level: ClickEffectLevel.LIGHT })
    .onClick(action);
  }

  // ===== 快速语音记账 =====
  private async startQuickVoiceAdd(): Promise<void> {
    // 加载分类
    await this.quickAddVM.loadCategories();

    this.voiceText = '';
    const success = await this.speechManager.startListening(
      (text: string) => {
        // 最终结果
        this.voiceText = text;
        this.isVoiceListening = false;
        this.processVoiceAndSave(text);
      },
      (text: string) => {
        // 实时结果
        this.voiceText = text;
      }
    );

    if (success) {
      this.isVoiceListening = true;
      promptAction.showToast({ message: '请说出记账内容...', duration: 2000 });
    } else {
      promptAction.showToast({ message: '启动语音识别失败', duration: 2000 });
    }
  }

  private async processVoiceAndSave(text: string): Promise<void> {
    if (!text || text.trim().length === 0) {
      promptAction.showToast({ message: '未识别到内容', duration: 2000 });
      return;
    }

    promptAction.showToast({ message: `识别结果: ${text}`, duration: 1500 });

    // 解析语音内容
    this.quickAddVM.onQuickInputChanged(text);

    // 等待解析完成（防抖）
    await this.sleep(600);

    try {
      // 尝试保存
      const rowId = await this.quickAddVM.save();
      promptAction.showToast({
        message: `✓ 记账成功！${this.quickAddVM.note} ${this.quickAddVM.amount}元`,
        duration: 2500
      });

      // 刷新首页数据
      await this.loadDataWithLog();

      // 重置 VM
      this.quickAddVM = new AddTransactionVM();
    } catch (error) {
      const errMsg = error instanceof Error ? error.message : '保存失败';
      // 如果解析不完整，跳转到手动添加页面
      if (errMsg.includes('金额') || errMsg.includes('分类')) {
        promptAction.showToast({ message: '解析不完整，请手动补充', duration: 2000 });
        router.pushUrl({
          url: 'view/pages/AddTransactionPage',
          params: { voiceText: text }
        });
      } else {
        promptAction.showToast({ message: errMsg, duration: 2000 });
      }
    }
  }

  private sleep(ms: number): Promise<void> {
    return new Promise(resolve => setTimeout(resolve, ms));
  }

  @Builder
  DeleteButton(id: number) {
    Button('删除')
      .fontSize(14)
      .fontColor('#FFFFFF')
      .backgroundColor(COLORS.expense)
      .borderRadius(8)
      .width(70)
      .height(50)
      .clickEffect({ level: ClickEffectLevel.LIGHT })
      .onClick(() => {
        AlertDialog.show({
          title: '确认删除',
          message: '确定要删除这条账单吗？',
          primaryButton: {
            value: '取消',
            action: () => {}
          },
          secondaryButton: {
            value: '删除',
            fontColor: COLORS.expense,
            action: async () => {
              await this.viewModel.deleteTransaction(id);
              // 删除后重新同步所有数据
              await this.loadDataWithLog();
              promptAction.showToast({
                message: '已删除',
                duration: 2000
              });
            }
          }
        });
      });
  }
}

export { HomePage };
