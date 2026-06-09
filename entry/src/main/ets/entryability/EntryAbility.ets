import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { DatabaseHelper } from '../model/DatabaseHelper';
import { UserManager } from '../model/UserManager';

const DOMAIN = 0xF000;

export default class EntryAbility extends UIAbility {
  async onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): Promise<void> {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    } catch (err) {
      hilog.error(DOMAIN, 'testTag', 'Failed to set colorMode. Cause: %{public}s', JSON.stringify(err));
    }
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
    
    // 先执行静默登录，确保用户ID可用
    await this.performSilentLogin();
    
    // 再初始化数据库（需要用户ID来插入分类数据）
    await DatabaseHelper.getInstance().init(this.context);
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Database initialized');
  }
  
  /**
   * 执行静默登录
   * 如果用户已登录华为账号且已授权，则自动登录应用
   */
  private async performSilentLogin(): Promise<void> {
    try {
      hilog.info(DOMAIN, 'testTag', '开始执行静默登录');
      
      const success = await UserManager.getInstance().performSilentLogin();
      
      if (success) {
        hilog.info(DOMAIN, 'testTag', '静默登录成功');
      } else {
        hilog.info(DOMAIN, 'testTag', '静默登录失败，设置访客用户');
        // 静默登录失败时，设置访客用户，确保数据库有用户ID可用
        UserManager.getInstance().setGuestUser();
      }
    } catch (error) {
      hilog.error(DOMAIN, 'testTag', '静默登录异常: %{public}s', JSON.stringify(error));
      // 异常时也设置访客用户
      UserManager.getInstance().setGuestUser();
    }
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    // 检查登录状态，决定加载哪个页面
    const isAuthenticated = UserManager.getInstance().isAuthenticated();
    const startPage = isAuthenticated ? 'view/pages/HomePage' : 'view/pages/LoginPage';
    
    hilog.info(DOMAIN, 'testTag', '用户登录状态: %{public}s, 启动页面: %{public}s', 
      isAuthenticated ? '已登录' : '未登录', startPage);

    // 设置窗口背景色
    windowStage.loadContent(startPage)
      .then(() => {
        hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');
        // 获取主窗口并设置背景色
        return windowStage.getMainWindow();
      })
      .then((win: window.Window) => {
        win.setWindowBackgroundColor('#F5F6FA');
      })
      .catch((err: Error) => {
        hilog.error(DOMAIN, 'testTag', 'Failed to load content or set background: %{public}s', JSON.stringify(err));
      });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}
