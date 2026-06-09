import { Category } from '../../model/Category';
import { DatabaseHelper } from '../../model/DatabaseHelper';
import { COLORS } from '../../common/constants';
import { router, promptAction } from '@kit.ArkUI';

// 可选图标列表
const CATEGORY_ICONS: string[] = ['📦', '🍔', '🚗', '🛒', '🎮', '📚', '🏠', '💊', '👗', '🧴', '💰', '💼', '🧧', '💳', '🎁', '✈️'];

/**
 * 分类管理页
 */
@Entry
@ComponentV2
struct CategoryManagePage {
  @Local expenseCategories: Category[] = [];
  @Local incomeCategories: Category[] = [];
  @Local showAddDialog: boolean = false;
  @Local newCategoryName: string = '';
  @Local newCategoryIcon: string = '📦';
  @Local newCategoryType: number = 0;

  aboutToAppear(): void {
    this.loadCategories();
  }

  async loadCategories(): Promise<void> {
    try {
      const db = DatabaseHelper.getInstance();
      const allCategories = await db.getAllCategories();
      
      this.expenseCategories = allCategories.filter((c: Category) => c.type === 0);
      this.incomeCategories = allCategories.filter((c: Category) => c.type === 1);
    } catch (error) {
      console.error('CategoryManagePage loadCategories error:', error);
    }
  }

  async deleteCategory(id: number): Promise<void> {
    try {
      const db = DatabaseHelper.getInstance();
      const result = await db.deleteCategory(id);
      
      if (result === 0) {
        await this.loadCategories();
        promptAction.showToast({ message: '删除成功', duration: 2000 });
      } else if (result === 1) {
        promptAction.showToast({ message: '预设分类不可删除', duration: 2000 });
      } else if (result === 2) {
        promptAction.showToast({ message: '该分类下有账单，无法删除', duration: 2000 });
      } else {
        promptAction.showToast({ message: '删除失败', duration: 2000 });
      }
    } catch (error) {
      console.error('deleteCategory error:', error);
      promptAction.showToast({ message: '删除失败', duration: 2000 });
    }
  }

  async addCategory(): Promise<void> {
    if (!this.newCategoryName || this.newCategoryName.trim().length === 0) {
      promptAction.showToast({ message: '请输入分类名称', duration: 2000 });
      return;
    }

    try {
      const db = DatabaseHelper.getInstance();
      await db.addCustomCategory(this.newCategoryName.trim(), this.newCategoryIcon, this.newCategoryType);
      this.showAddDialog = false;
      await this.loadCategories();
      promptAction.showToast({ message: '添加成功', duration: 2000 });
    } catch (error) {
      console.error('addCategory error:', error);
      promptAction.showToast({ message: '添加失败', duration: 2000 });
    }
  }

  build() {
    Column() {
      // 标题栏
      this.TitleBar();

      // 主内容
      Scroll() {
        Column() {
          // 支出分类
          this.CategorySection('支出分类', this.expenseCategories, 0);

          // 收入分类
          this.CategorySection('收入分类', this.incomeCategories, 1);
        }
        .width('100%');
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off);

      // 新增分类按钮
      this.AddButton();
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLORS.background)
    .bindSheet($$this.showAddDialog, this.AddCategorySheet(), {
      height: 400,
      backgroundColor: COLORS.cardBackground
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
      .onClick(() => {
        router.back();
      });

      Text('分类管理')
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
  CategorySection(title: string, categories: Category[], type: number) {
    Column() {
      Text(title)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLORS.textPrimary)
        .margin({ bottom: 12 });

      List() {
        ForEach(categories, (category: Category) => {
          ListItem() {
            Row() {
              // 分类图标
              Column() {
                Text(category.icon)
                  .fontSize(24);
              }
              .width(44)
              .height(44)
              .borderRadius(22)
              .backgroundColor('#F5F5F5')
              .justifyContent(FlexAlign.Center);

              // 分类名称
              Text(category.name)
                .fontSize(16)
                .fontColor(COLORS.textPrimary)
                .margin({ left: 12 });

              Blank();

              // 预设标签
              if (category.isDefault === 1) {
                Text('预设')
                  .fontSize(12)
                  .fontColor(COLORS.textSecondary)
                  .backgroundColor('#F5F5F5')
                  .borderRadius(4)
                  .padding({ left: 8, right: 8, top: 4, bottom: 4 });
              }
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })
            .backgroundColor(COLORS.cardBackground)
            .borderRadius(8);
          }
          .swipeAction({
            end: category.isDefault === 0 ? this.DeleteButton(category) : undefined
          });
        }, (category: Category) => category.id.toString());
      }
      .width('100%')
      .divider({ strokeWidth: 1, color: COLORS.border, startMargin: 60, endMargin: 0 });
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .margin({ bottom: 8 });
  }

  @Builder
  DeleteButton(category: Category) {
    Button('删除')
      .fontSize(14)
      .fontColor('#FFFFFF')
      .backgroundColor(COLORS.expense)
      .borderRadius(8)
      .width(70)
      .height(50)
      .onClick(() => {
        AlertDialog.show({
          title: '确认删除',
          message: '确定要删除该分类吗？',
          primaryButton: {
            value: '取消',
            action: () => {}
          },
          secondaryButton: {
            value: '删除',
            fontColor: COLORS.expense,
            action: async () => {
              await this.deleteCategory(category.id);
            }
          }
        });
      });
  }

  @Builder
  AddButton() {
    Button('+ 新增分类')
      .width('90%')
      .height(50)
      .fontSize(18)
      .fontColor('#FFFFFF')
      .backgroundColor(COLORS.primary)
      .borderRadius(12)
      .margin({ bottom: 30 })
      .onClick(() => {
        this.newCategoryName = '';
        this.newCategoryIcon = '📦';
        this.newCategoryType = 0;
        this.showAddDialog = true;
      });
  }

  @Builder
  AddCategorySheet() {
    Column() {
      // 标题
      Text('新增分类')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLORS.textPrimary)
        .margin({ top: 20, bottom: 20 });

      // 类型选择
      Row() {
        Text('类型：')
          .fontSize(16)
          .fontColor(COLORS.textPrimary);

        Row() {
          Text('支出')
            .fontSize(14)
            .fontColor(this.newCategoryType === 0 ? COLORS.primary : COLORS.textSecondary)
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .backgroundColor(this.newCategoryType === 0 ? '#E3F2FD' : '#F5F5F5')
            .borderRadius(8)
            .onClick(() => {
              this.newCategoryType = 0;
            });

          Text('收入')
            .fontSize(14)
            .fontColor(this.newCategoryType === 1 ? COLORS.primary : COLORS.textSecondary)
            .padding({ left: 16, right: 16, top: 8, bottom: 8 })
            .backgroundColor(this.newCategoryType === 1 ? '#E3F2FD' : '#F5F5F5')
            .borderRadius(8)
            .margin({ left: 12 })
            .onClick(() => {
              this.newCategoryType = 1;
            });
        };
      }
      .width('100%')
      .padding({ left: 20, right: 20 })
      .margin({ bottom: 16 });

      // 分类名称输入
      Row() {
        Text('名称：')
          .fontSize(16)
          .fontColor(COLORS.textPrimary);

        TextInput({ text: $$this.newCategoryName, placeholder: '请输入分类名称' })
          .fontSize(16)
          .fontColor(COLORS.textPrimary)
          .backgroundColor('#F5F5F5')
          .borderRadius(8)
          .layoutWeight(1);
      }
      .width('100%')
      .padding({ left: 20, right: 20 })
      .margin({ bottom: 16 });

      // 图标选择
      Row() {
        Text('图标：')
          .fontSize(16)
          .fontColor(COLORS.textPrimary);

        this.IconPicker();
      }
      .width('100%')
      .padding({ left: 20, right: 20 })
      .margin({ bottom: 20 });

      // 确认按钮
      Button('确认添加')
        .width('90%')
        .height(44)
        .fontSize(16)
        .fontColor('#FFFFFF')
        .backgroundColor(COLORS.primary)
        .borderRadius(8)
        .onClick(async () => {
          await this.addCategory();
        });
    }
    .width('100%');
  }

  @Builder
  IconPicker() {
    Flex({ wrap: FlexWrap.Wrap }) {
      ForEach(CATEGORY_ICONS, (icon: string) => {
        Column() {
          Text(icon)
            .fontSize(24);
        }
        .width(44)
        .height(44)
        .borderRadius(8)
        .backgroundColor(this.newCategoryIcon === icon ? '#E3F2FD' : '#F5F5F5')
        .borderWidth(this.newCategoryIcon === icon ? 2 : 0)
        .borderColor(COLORS.primary)
        .justifyContent(FlexAlign.Center)
        .margin({ right: 8, bottom: 8 })
        .onClick(() => {
          this.newCategoryIcon = icon;
        });
      }, (icon: string) => icon);
    }
    .layoutWeight(1);
  }
}

export { CategoryManagePage };
