import { AddTransactionVM, ParseResult } from '../../viewmodel/AddTransactionVM';
import { CategoryPicker } from '../components/CategoryPicker';
import { AIRecommendPopup } from '../components/AIRecommendPopup';
import { Category } from '../../model/Category';
import { COLORS } from '../../common/constants';
import { router, promptAction } from '@kit.ArkUI';
import { SpeechRecognizerManager } from '../../viewmodel/SpeechRecognizerManager';

/**
 * 记账页
 */
@Entry
@ComponentV2
struct AddTransactionPage {
  @Local viewModel: AddTransactionVM = new AddTransactionVM();
  @Local showSaveLoading: boolean = false;
  @Local showDatePicker: boolean = false;
  @Local isVoiceListening: boolean = false;
  @Local voiceText: string = '';
  private speechManager: SpeechRecognizerManager = SpeechRecognizerManager.getInstance();

  aboutToAppear(): void {
    this.viewModel.loadCategories();

    // 检查路由参数
    const params = router.getParams() as Record<string, Object>;
    if (params) {
      // 编辑模式
      if (params['transactionId']) {
        const transactionId = params['transactionId'] as number;
        if (transactionId > 0) {
          this.viewModel.loadTransaction(transactionId);
        }
      }
      // 从快速语音记账跳转，带语音文本
      if (params['voiceText']) {
        const voiceText = params['voiceText'] as string;
        this.viewModel.quickInput = voiceText;
        this.viewModel.onQuickInputChanged(voiceText);
      }
    }
  }

  build() {
    Column() {
      // 标题栏
      this.TitleBar();

      // 主内容
      Scroll() {
        Column() {
          // 一句话输入框（编辑模式下隐藏）
          if (this.viewModel.editTransactionId === 0) {
            this.QuickInputSection();
          }

          // AI 解析结果卡片
          if (this.viewModel.showParseCard && this.viewModel.parseResult) {
            this.ParseResultCard();
          }

          // 支出/收入 Tab 切换（手动表单或解析失败时显示）
          if (this.viewModel.showManualForm || !this.viewModel.showParseCard) {
            this.TypeTabs();
          }

          // 原有表单区域（手动模式或展开时显示）
          if (this.viewModel.showManualForm || !this.viewModel.showParseCard) {
            // 金额输入
            this.AmountInput();

            // 分类选择器
            this.CategorySection();

            // 备注输入
            this.NoteInput();

            // 日期选择
            this.DateSection();
          }
        }
        .width('100%');
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .padding({ left: 16, right: 16, top: 16 });

      // 底部保存按钮
      this.SaveButton();
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.background)
    .bindSheet($$this.viewModel.showAIRecommend, this.AIPopupSheet(), {
      height: 400,
      backgroundColor: COLORS.cardBackground,
      dragBar: false
    });
  }

  @Builder
  TitleBar() {
    Row() {
      // 返回按钮
      Column() {
        Text('←')
          .fontSize(24)
          .fontColor(COLORS.textPrimary);
      }
      .width(40)
      .height(40)
      .justifyContent(FlexAlign.Center)
      .clickEffect({ level: ClickEffectLevel.LIGHT })
      .onClick(() => {
        router.back();
      });

      Text(this.viewModel.editTransactionId > 0 ? '编辑账单' : '记一笔')
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLORS.textPrimary)
        .layoutWeight(1)
        .textAlign(TextAlign.Center);

      // 占位
      Column()
        .width(40)
        .height(40);
    }
    .width('100%')
    .padding({ top: 12, bottom: 12 });
  }

  @Builder
  QuickInputSection() {
    Column() {
      Row() {
        Text('一句话记账')
          .fontSize(14)
          .fontColor(COLORS.textSecondary);
        
        Blank();
        
        // 语音输入按钮
        Column() {
          if (this.isVoiceListening) {
            // 录音中动画
            Row() {
              LoadingProgress()
                .width(16)
                .height(16)
                .color(COLORS.primary);
              Text(' 录音中...')
                .fontSize(12)
                .fontColor(COLORS.primary);
            }
          } else {
            Row() {
              Text('🎤')
                .fontSize(16);
              Text(' 语音')
                .fontSize(12)
                .fontColor(COLORS.textSecondary);
            }
          }
        }
        .padding({ left: 12, right: 12, top: 6, bottom: 6 })
        .borderRadius(16)
        .backgroundColor(this.isVoiceListening ? '#E3F2FD' : COLORS.cardBackground)
        .clickEffect({ level: ClickEffectLevel.LIGHT })
        .onClick(() => {
          if (this.isVoiceListening) {
            // 停止录音
            this.speechManager.stopListening();
            this.isVoiceListening = false;
          } else {
            // 开始录音
            this.voiceText = '';
            this.speechManager.startListening(
              (text: string) => {
                // 最终结果
                this.voiceText = text;
                this.isVoiceListening = false;
                // 填入输入框
                this.viewModel.quickInput = text;
                this.viewModel.onQuickInputChanged(text);
                promptAction.showToast({ message: '识别完成: ' + text });
              },
              (text: string) => {
                // 实时结果
                this.voiceText = text;
              }
            ).then((success: boolean) => {
              if (success) {
                this.isVoiceListening = true;
                promptAction.showToast({ message: '请说话...' });
              } else {
                promptAction.showToast({ message: '启动语音识别失败' });
              }
            });
          }
        });
      }
      .width('100%')
      .margin({ bottom: 8 });

      // 输入框
      Row() {
        TextInput({ text: $$this.viewModel.quickInput, placeholder: '说一句，如：食堂午饭 35 块' })
          .fontSize(16)
          .fontColor(COLORS.textPrimary)
          .backgroundColor(COLORS.cardBackground)
          .borderRadius(16)
          .height(50)
          .layoutWeight(1)
          .padding({ left: 16, right: 16 })
          .onChange((value: string) => {
            this.viewModel.onQuickInputChanged(value);
          });
      }
      .width('100%');

      // 展开手动表单按钮
      if (!this.viewModel.showManualForm && this.viewModel.showParseCard) {
        Row() {
          Text('手动输入')
            .fontSize(14)
            .fontColor(COLORS.primary);
        }
        .width('100%')
        .justifyContent(FlexAlign.End)
        .margin({ top: 8 })
        .clickEffect({ level: ClickEffectLevel.LIGHT })
        .onClick(() => {
          this.viewModel.expandManualForm();
        });
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ bottom: 16 });
  }

  @Builder
  ParseResultCard() {
    Column() {
      // 卡片标题
      Row() {
        Text('🤖')
          .fontSize(18)
          .margin({ right: 8 });

        Text('AI 解析结果')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLORS.textPrimary);

        Blank();

        if (this.viewModel.parseResult?.success) {
          Text('✓')
            .fontSize(18)
            .fontColor(COLORS.income);
        } else {
          Text('请补充信息')
            .fontSize(12)
            .fontColor(COLORS.expense);
        }
      }
      .width('100%')
      .margin({ bottom: 16 });

      // 解析结果内容
      if (this.viewModel.parseResult) {
        // 金额行
        Row() {
          Text('金额')
            .fontSize(14)
            .fontColor(COLORS.textSecondary)
            .width(60);

          if (this.viewModel.parseResult.amount !== null) {
            Text('¥' + this.viewModel.parseResult.amount.toFixed(2))
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLORS.primary);
          } else {
            Text('未识别')
              .fontSize(16)
              .fontColor(COLORS.expense);
          }
        }
        .width('100%')
        .margin({ bottom: 12 });

        // 备注行
        Row() {
          Text('备注')
            .fontSize(14)
            .fontColor(COLORS.textSecondary)
            .width(60);

          Text(this.viewModel.parseResult.note)
            .fontSize(16)
            .fontColor(COLORS.textPrimary);
        }
        .width('100%')
        .margin({ bottom: 12 });

        // 分类行
        Row() {
          Text('分类')
            .fontSize(14)
            .fontColor(COLORS.textSecondary)
            .width(60);

          if (this.viewModel.parseResult.categoryName) {
            Row() {
              Text(this.viewModel.parseResult.categoryName)
                .fontSize(16)
                .fontColor(COLORS.textPrimary);

              // 置信度标签
              if (this.viewModel.parseResult.confidence === 'high') {
                Text('高置信')
                  .fontSize(12)
                  .fontColor('#FFFFFF')
                  .backgroundColor(COLORS.income)
                  .borderRadius(4)
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .margin({ left: 8 });
              } else if (this.viewModel.parseResult.confidence === 'medium') {
                Text('中置信')
                  .fontSize(12)
                  .fontColor('#FFFFFF')
                  .backgroundColor('#F39C12')
                  .borderRadius(4)
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .margin({ left: 8 });
              }
            }
          } else {
            Text('待选择')
              .fontSize(16)
              .fontColor(COLORS.textSecondary);
          }
        }
        .width('100%')
        .margin({ bottom: 16 });

        // 操作按钮
        if (this.viewModel.parseResult.success && this.viewModel.parseResult.categoryName) {
          Row() {
            Button('接受推荐')
              .fontSize(14)
              .fontColor('#FFFFFF')
              .backgroundColor(COLORS.primary)
              .borderRadius(8)
              .layoutWeight(1)
              .onClick(() => {
                this.viewModel.acceptParseResult();
              });

            Button('手动调整')
              .fontSize(14)
              .fontColor(COLORS.primary)
              .backgroundColor(Color.Transparent)
              .border({ width: 1, color: COLORS.primary })
              .borderRadius(8)
              .layoutWeight(1)
              .margin({ left: 12 })
              .onClick(() => {
                this.viewModel.expandManualForm();
              });
          }
          .width('100%');
        } else if (this.viewModel.parseResult.success) {
          // 金额识别成功但分类未匹配
          Button('选择分类')
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(COLORS.primary)
            .borderRadius(8)
            .width('100%')
            .onClick(() => {
              this.viewModel.expandManualForm();
            });
        }
      }
    }
    .width('100%')
    .padding(16)
    .backgroundColor(COLORS.cardBackground)
    .borderRadius(16)
    .shadow({ radius: 8, color: 'rgba(0, 0, 0, 0.08)', offsetY: 2 })
    .margin({ bottom: 16 });
  }

  @Builder
  TypeTabs() {
    Row() {
      // 支出 Tab
      Column() {
        Text('支出')
          .fontSize(16)
          .fontWeight(this.viewModel.type === 0 ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.viewModel.type === 0 ? COLORS.primary : COLORS.textSecondary);

        if (this.viewModel.type === 0) {
          Column()
            .width(40)
            .height(3)
            .backgroundColor(COLORS.primary)
            .borderRadius(2)
            .margin({ top: 6 });
        }
      }
      .layoutWeight(1)
      .padding({ bottom: 8 })
      .clickEffect({ level: ClickEffectLevel.LIGHT })
      .onClick(() => {
        this.viewModel.switchType(0);
      });

      // 收入 Tab
      Column() {
        Text('收入')
          .fontSize(16)
          .fontWeight(this.viewModel.type === 1 ? FontWeight.Bold : FontWeight.Normal)
          .fontColor(this.viewModel.type === 1 ? COLORS.primary : COLORS.textSecondary);

        if (this.viewModel.type === 1) {
          Column()
            .width(40)
            .height(3)
            .backgroundColor(COLORS.primary)
            .borderRadius(2)
            .margin({ top: 6 });
        }
      }
      .layoutWeight(1)
      .padding({ bottom: 8 })
      .clickEffect({ level: ClickEffectLevel.LIGHT })
      .onClick(() => {
        this.viewModel.switchType(1);
      });
    }
    .width('100%')
    .margin({ bottom: 20 });
  }

  @Builder
  AmountInput() {
    Row() {
      Text('¥')
        .fontSize(32)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLORS.textPrimary);

      TextInput({ text: $$this.viewModel.amount, placeholder: '0.00' })
        .type(InputType.Number)
        .fontSize(32)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLORS.textPrimary)
        .fontFamily('monospace')
        .backgroundColor(Color.Transparent)
        .layoutWeight(1)
        .onChange((value: string) => {
          // 限制两位小数
          const parts = value.split('.');
          if (parts.length === 2 && parts[1].length > 2) {
            this.viewModel.amount = parts[0] + '.' + parts[1].substring(0, 2);
          }
        });
    }
    .width('100%')
    .padding({ bottom: 20 });
  }

  @Builder
  CategorySection() {
    Column() {
      Text('选择分类')
        .fontSize(14)
        .fontColor(COLORS.textSecondary)
        .margin({ bottom: 12 });

      if (this.viewModel.type === 0) {
        CategoryPicker({
          categories: this.viewModel.expenseCategories,
          selectedId: this.viewModel.selectedCategoryId,
          onSelect: (category: Category) => {
            this.viewModel.selectedCategoryId = category.id;
          }
        });
      } else {
        CategoryPicker({
          categories: this.viewModel.incomeCategories,
          selectedId: this.viewModel.selectedCategoryId,
          onSelect: (category: Category) => {
            this.viewModel.selectedCategoryId = category.id;
          }
        });
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ bottom: 20 });
  }

  @Builder
  NoteInput() {
    Column() {
      Text('备注')
        .fontSize(14)
        .fontColor(COLORS.textSecondary)
        .margin({ bottom: 8 });

      TextInput({ text: $$this.viewModel.note, placeholder: '备注（如食堂午饭）' })
        .fontSize(16)
        .fontColor(COLORS.textPrimary)
        .backgroundColor(COLORS.cardBackground)
        .borderRadius(16)
        .height(44)
        .padding({ left: 16, right: 16 })
        .onChange((value: string) => {
          this.viewModel.onNoteChanged(value);
        });
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .margin({ bottom: 20 });
  }

  @Builder
  DateSection() {
    Column() {
      Text('日期')
        .fontSize(14)
        .fontColor(COLORS.textSecondary)
        .margin({ bottom: 8 });

      Row() {
        Text(this.viewModel.date)
          .fontSize(16)
          .fontColor(COLORS.textPrimary);

        Blank();

        Text('修改')
          .fontSize(14)
          .fontColor(COLORS.primary);
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })
      .backgroundColor(COLORS.cardBackground)
      .borderRadius(16)
      .shadow({ radius: 8, color: 'rgba(0, 0, 0, 0.08)', offsetY: 2 })
      .clickEffect({ level: ClickEffectLevel.LIGHT })
      .onClick(() => {
        this.showDatePicker = true;
      });
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .bindSheet($$this.showDatePicker, this.DatePickerSheet(), {
      height: 300,
      backgroundColor: COLORS.cardBackground
    });
  }

  @Builder
  SaveButton() {
    Button(this.viewModel.editTransactionId > 0 ? '保存修改' : '保存')
      .width('90%')
      .height(50)
      .fontSize(18)
      .fontColor('#FFFFFF')
      .backgroundColor(COLORS.primary)
      .borderRadius(16)
      .margin({ bottom: 30 })
      .shadow({ radius: 8, color: 'rgba(74, 144, 217, 0.3)', offsetY: 2 })
      .clickEffect({ level: ClickEffectLevel.LIGHT })
      .enabled(!this.showSaveLoading)
      .onClick(async () => {
        await this.handleSave();
      });
  }

  @Builder
  AIPopupSheet() {
    if (this.viewModel.recommendedCategory && this.viewModel.aiResult) {
      AIRecommendPopup({
        category: this.viewModel.recommendedCategory,
        matchedKeywords: this.viewModel.aiResult.matchedKeywords,
        confidence: this.viewModel.aiResult.confidence,
        isVisible: this.viewModel.showAIRecommend,
        onAccept: () => {
          this.viewModel.acceptAIRecommend();
        },
        onReject: () => {
          this.viewModel.rejectAIRecommend();
        }
      });
    }
  }

  @Builder
  DatePickerSheet() {
    Column() {
      Row() {
        Button('取消')
          .fontSize(16)
          .fontColor(COLORS.textSecondary)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.showDatePicker = false;
          });

        Blank();

        Button('确定')
          .fontSize(16)
          .fontColor(COLORS.primary)
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            this.showDatePicker = false;
          });
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 });

      DatePicker({
        selected: new Date(this.viewModel.date)
      })
        .onChange((value: DatePickerResult) => {
          const year = value.year ?? new Date().getFullYear();
          const month = String((value.month ?? new Date().getMonth()) + 1).padStart(2, '0');
          const day = String(value.day ?? new Date().getDate()).padStart(2, '0');
          this.viewModel.date = `${year}-${month}-${day}`;
        });
    }
    .width('100%');
  }

  private async handleSave(): Promise<void> {
    try {
      this.showSaveLoading = true;
      await this.viewModel.save();

      const message = this.viewModel.editTransactionId > 0 ? '修改成功' : '记账成功';
      promptAction.showToast({
        message: message,
        duration: 2000
      });

      router.back();
    } catch (error) {
      const errorMsg = error instanceof Error ? error.message : '保存失败';
      promptAction.showToast({
        message: errorMsg,
        duration: 2000
      });
    } finally {
      this.showSaveLoading = false;
    }
  }
}

export { AddTransactionPage };
