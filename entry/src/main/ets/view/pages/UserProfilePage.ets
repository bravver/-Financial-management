import { router, promptAction } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { UserManager, UserInfo } from '../../model/UserManager';
import { picker, fileIo } from '@kit.CoreFileKit';
import { DatabaseHelper } from '../../model/DatabaseHelper';
import { Category } from '../../model/Category';
import { Transaction } from '../../model/Transaction';
import { common } from '@kit.AbilityKit';
import { util } from '@kit.ArkTS';

const DOMAIN = 0xF000;
const TAG = 'UserProfilePage';

// 导出数据接口定义
interface ExportTransaction {
  id: number;
  amount: number;
  type: number;
  categoryId: number;
  note: string;
  date: string;
  createdAt: string;
}

interface ExportCategory {
  id: number;
  name: string;
  icon: string;
  type: number;
  sortOrder: number;
  isDefault: number;
}

interface ExportData {
  exportTime: string;
  version: string;
  transactions: ExportTransaction[];
  categories: ExportCategory[];
}

@Entry
@Component
struct UserProfilePage {
  @State userInfo: UserInfo | null = null;
  @State isLoggedIn: boolean = false;
  @State avatarUri: string = '';
  @State isGuest: boolean = false;

  aboutToAppear() {
    this.loadUserInfo();
  }

  loadUserInfo() {
    this.userInfo = UserManager.getInstance().getUserInfo();
    this.isLoggedIn = UserManager.getInstance().isAuthenticated();
    this.avatarUri = this.userInfo?.avatar || '';
    this.isGuest = this.userInfo?.unionId === 'guest_fish_001';
    hilog.info(DOMAIN, TAG, '加载用户信息: %{public}s', JSON.stringify(this.userInfo));
  }

  async pickAvatar() {
    try {
      let picker = new photoAccessHelper.PhotoViewPicker();
      let options = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      let result: photoAccessHelper.PhotoSelectResult = await picker.select(options);
      if (result && result.photoUris.length > 0) {
        const selectedUri: string = result.photoUris[0];
        this.avatarUri = selectedUri;
        UserManager.getInstance().updateAvatar(selectedUri);
        promptAction.showToast({
          message: '头像已更新',
          duration: 1500
        });
      }
    } catch (error) {
      hilog.error(DOMAIN, TAG, '选择头像失败: %{public}s', JSON.stringify(error));
      promptAction.showToast({
        message: '无法访问相册，请检查权限',
        duration: 2000
      });
    }
  }

  async handleLogout() {
    AlertDialog.show({
      title: '退出登录',
      message: '确定要退出登录吗？',
      alignment: DialogAlignment.Center,
      primaryButton: {
        value: '取消',
        action: () => {}
      },
      secondaryButton: {
        value: '确定',
        fontColor: Color.Red,
        action: async () => {
          await UserManager.getInstance().signOut();
          hilog.info(DOMAIN, TAG, '用户已退出登录');
          router.replaceUrl({
            url: 'view/pages/LoginPage'
          });
        }
      }
    });
  }

  /**
   * 导出数据到JSON文件
   */
  async exportData() {
    // 弹出选择对话框
    AlertDialog.show({
      title: '数据导出',
      message: '请选择导出方式',
      alignment: DialogAlignment.Center,
      primaryButton: {
        value: '导出到文件管理',
        action: () => {
          this.exportToFileManager();
        }
      },
      secondaryButton: {
        value: '导出到应用内部',
        fontColor: '#4A90D9',
        action: () => {
          this.exportToSandbox();
        }
      }
    });
  }

  /**
   * 导出到文件管理器（真机推荐）
   */
  async exportToFileManager() {
    try {
      promptAction.showToast({
        message: '正在准备导出数据...',
        duration: 1500
      });

      const db = DatabaseHelper.getInstance();
      const transactions = await db.getAllTransactions();
      const categories = await db.getAllCategories();

      const exportData: ExportData = {
        exportTime: new Date().toISOString(),
        version: '1.0',
        transactions: transactions.map((t: Transaction): ExportTransaction => ({
          id: t.id,
          amount: t.amount,
          type: t.type,
          categoryId: t.categoryId,
          note: t.note,
          date: t.date,
          createdAt: t.createdAt
        })),
        categories: categories.map((c: Category): ExportCategory => ({
          id: c.id,
          name: c.name,
          icon: c.icon,
          type: c.type,
          sortOrder: c.sortOrder,
          isDefault: c.isDefault
        }))
      };

      const jsonStr = JSON.stringify(exportData, null, 2);
      const now = new Date();
      const fileName = `记账数据_${now.getFullYear()}${String(now.getMonth() + 1).padStart(2, '0')}${String(now.getDate()).padStart(2, '0')}_${String(now.getHours()).padStart(2, '0')}${String(now.getMinutes()).padStart(2, '0')}.json`;

      const context = getContext(this) as common.UIAbilityContext;
      const documentSaveOptions = new picker.DocumentSaveOptions();
      documentSaveOptions.newFileNames = [fileName];
      documentSaveOptions.fileSuffixChoices = ['JSON文件|.json'];

      const documentViewPicker = new picker.DocumentViewPicker(context);
      const uris = await documentViewPicker.save(documentSaveOptions);

      if (uris && uris.length > 0) {
        const uri = uris[0];
        const file = fileIo.openSync(uri, fileIo.OpenMode.WRITE_ONLY);
        const textEncoder = new util.TextEncoder();
        const buffer = textEncoder.encodeInto(jsonStr);
        fileIo.writeSync(file.fd, buffer);
        fileIo.closeSync(file);

        promptAction.showToast({
          message: `导出成功！共${transactions.length}条账单`,
          duration: 2000
        });
      } else {
        promptAction.showToast({
          message: '已取消导出',
          duration: 1500
        });
      }
    } catch (error) {
      const err = error as Error;
      hilog.error(DOMAIN, TAG, '导出到文件管理失败: %{public}s', err.message || JSON.stringify(error));
      promptAction.showToast({
        message: `导出失败，请尝试"导出到应用内部"`,
        duration: 3000
      });
    }
  }

  /**
   * 导出到应用沙箱目录（模拟器可用）
   */
  async exportToSandbox() {
    try {
      promptAction.showToast({
        message: '正在导出...',
        duration: 1500
      });

      const db = DatabaseHelper.getInstance();
      const transactions = await db.getAllTransactions();
      const categories = await db.getAllCategories();

      const exportData: ExportData = {
        exportTime: new Date().toISOString(),
        version: '1.0',
        transactions: transactions.map((t: Transaction): ExportTransaction => ({
          id: t.id,
          amount: t.amount,
          type: t.type,
          categoryId: t.categoryId,
          note: t.note,
          date: t.date,
          createdAt: t.createdAt
        })),
        categories: categories.map((c: Category): ExportCategory => ({
          id: c.id,
          name: c.name,
          icon: c.icon,
          type: c.type,
          sortOrder: c.sortOrder,
          isDefault: c.isDefault
        }))
      };

      const jsonStr = JSON.stringify(exportData, null, 2);
      const now = new Date();
      const fileName = `记账数据_${now.getFullYear()}${String(now.getMonth() + 1).padStart(2, '0')}${String(now.getDate()).padStart(2, '0')}_${String(now.getHours()).padStart(2, '0')}${String(now.getMinutes()).padStart(2, '0')}.json`;

      // 导出到应用沙箱目录
      const context = getContext(this) as common.UIAbilityContext;
      const filePath = context.filesDir + '/' + fileName;
      
      // 写入文件
      const file = fileIo.openSync(filePath, fileIo.OpenMode.CREATE | fileIo.OpenMode.WRITE_ONLY);
      const textEncoder = new util.TextEncoder();
      const buffer = textEncoder.encodeInto(jsonStr);
      fileIo.writeSync(file.fd, buffer);
      fileIo.closeSync(file);

      hilog.info(DOMAIN, TAG, '导出到沙箱成功: %{public}s', filePath);
      
      // 显示成功对话框
      AlertDialog.show({
        title: '导出成功',
        message: `文件已保存到应用内部目录：\n${fileName}\n\n共导出 ${transactions.length} 条账单记录`,
        alignment: DialogAlignment.Center,
        primaryButton: {
          value: '确定',
          action: () => {}
        }
      });
    } catch (error) {
      const err = error as Error;
      hilog.error(DOMAIN, TAG, '导出到沙箱失败: %{public}s', err.message || JSON.stringify(error));
      promptAction.showToast({
        message: `导出失败: ${err.message || '未知错误'}`,
        duration: 3000
      });
    }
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
        .onClick(() => {
          router.back();
        })

        Text('个人中心')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Blank().width(40)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 12, bottom: 12 })

      Scroll() {
        Column() {
          // ===== 用户头像和信息卡片 =====
          Column() {
            // 头像区域（可点击上传）
            Stack() {
              if (this.avatarUri) {
                Image(this.avatarUri)
                  .width(80)
                  .height(80)
                  .borderRadius(40)
                  .objectFit(ImageFit.Cover)
              } else {
                // 默认头像
                Circle()
                  .width(80)
                  .height(80)
                  .fill('#E8F0FE')
                Text('🐟')
                  .fontSize(36)
              }

              // 拍照/上传图标
              Circle()
                .width(28)
                .height(28)
                .fill('#4A90D9')
                .position({ right: -2, bottom: 0 })
              Text('📷')
                .fontSize(14)
                .position({ right: 5, bottom: 3 })
            }
            .width(80)
            .height(80)
            .margin({ top: 24 })
            .onClick(() => {
              this.pickAvatar();
            })

            // 用户昵称
            Text(this.userInfo?.nickname || 'fish')
              .fontSize(22)
              .fontWeight(FontWeight.Bold)
              .margin({ top: 12 })

            // 用户ID
            Row() {
              Text('ID:')
                .fontSize(13)
                .fontColor($r('sys.color.ohos_id_color_text_secondary'))
              Text('fish')
                .fontSize(13)
                .fontColor('#4A90D9')
                .fontWeight(FontWeight.Medium)
            }
            .margin({ top: 4 })

            // 账号类型标签
            if (this.isGuest) {
              Row() {
                Text('🎭 访客模式')
                  .fontSize(12)
                  .fontColor('#FF8C00')
              }
              .padding({ left: 12, right: 12, top: 4, bottom: 4 })
              .backgroundColor('#FFF8E1')
              .borderRadius(12)
              .margin({ top: 8 })
            } else {
              Text(this.userInfo?.phoneNumber || '')
                .fontSize(13)
                .fontColor($r('sys.color.ohos_id_color_text_secondary'))
                .margin({ top: 8 })
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)

          // ===== 数据概览卡片 =====
          Row() {
            this.StatItem('📊', '账单统计', '查看明细')
            Divider()
              .vertical(true)
              .height(30)
              .color('#E8E8E8')
            this.StatItem('🏷️', '分类管理', '自定义分类')
            Divider()
              .vertical(true)
              .height(30)
              .color('#E8E8E8')
            this.StatItem('💰', '预算管理', '每月预算')
          }
          .width('100%')
          .height(80)
          .backgroundColor(Color.White)
          .borderRadius(12)
          .margin({ top: 20, left: 16, right: 16 })
          .shadow({ radius: 4, color: 'rgba(0,0,0,0.06)', offsetY: 2 })

          // ===== 设置列表 =====
          Column() {
            this.MenuItem('🔔', '消息通知', '开启后接收提醒', () => {
              hilog.info(DOMAIN, TAG, '点击消息通知');
            })
            Divider().width('100%').color('#F0F0F0')

            this.MenuItem('🔒', '账号安全', '密码与安全设置', () => {
              hilog.info(DOMAIN, TAG, '点击账号安全');
            })
            Divider().width('100%').color('#F0F0F0')

            this.MenuItem('💾', '数据导出', '备份你的账单数据', () => {
              this.exportData();
            })
            Divider().width('100%').color('#F0F0F0')

            this.MenuItem('📖', '帮助反馈', '常见问题与反馈', () => {
              hilog.info(DOMAIN, TAG, '点击帮助反馈');
            })
            Divider().width('100%').color('#F0F0F0')

            this.MenuItem('ℹ️', '关于应用', 'v1.0.0', () => {
              hilog.info(DOMAIN, TAG, '点击关于');
            })
          }
          .width('100%')
          .backgroundColor(Color.White)
          .borderRadius(12)
          .margin({ top: 16, left: 16, right: 16 })

          // ===== 退出登录 =====
          Button('退出登录')
            .width('100%')
            .height(44)
            .fontSize(16)
            .fontColor('#FF4444')
            .backgroundColor(Color.White)
            .borderRadius(12)
            .margin({ top: 24, left: 16, right: 16, bottom: 40 })
            .onClick(() => {
              this.handleLogout();
            })
        }
        .width('100%')
        .padding({ bottom: 32 })
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F6FA')
  }

  @Builder
  StatItem(icon: string, title: string, subtitle: string) {
    Column() {
      Text(icon)
        .fontSize(22)
      Text(title)
        .fontSize(12)
        .fontWeight(FontWeight.Medium)
        .margin({ top: 4 })
      Text(subtitle)
        .fontSize(10)
        .fontColor($r('sys.color.ohos_id_color_text_secondary'))
    }
    .layoutWeight(1)
    .justifyContent(FlexAlign.Center)
    .onClick(() => {
      if (title === '账单统计') {
        router.pushUrl({ url: 'view/pages/StatsPage' });
      } else if (title === '分类管理') {
        router.pushUrl({ url: 'view/pages/CategoryManagePage' });
      } else if (title === '预算管理') {
        router.pushUrl({ url: 'view/pages/BudgetPage' });
      }
    })
  }

  @Builder
  MenuItem(icon: string, title: string, desc: string, onClick: () => void) {
    Row() {
      Text(icon)
        .fontSize(20)
        .margin({ right: 12 })

      Column() {
        Text(title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .width('100%')
        Text(desc)
          .fontSize(12)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
          .width('100%')
          .margin({ top: 2 })
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Image($r('sys.media.ohos_ic_compnent_titlebar_back'))
        .width(16)
        .height(16)
        .fillColor('#C0C0C0')
        .rotate({ angle: 180 })
    }
    .width('100%')
    .height(56)
    .padding({ left: 16, right: 16 })
    .onClick(onClick)
  }
}
