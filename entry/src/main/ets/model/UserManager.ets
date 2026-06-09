import { authentication } from '@kit.AccountKit';
import { util } from '@kit.ArkTS';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0xF000;
const TAG = 'UserManager';

/**
 * 用户信息接口
 */
export interface UserInfo {
  unionId: string;      // 用户唯一标识
  openId: string;       // 应用内唯一标识
  phoneNumber?: string; // 手机号
  nickname?: string;    // 昵称
  avatar?: string;      // 头像
}

/**
 * 用户管理类 - 单例模式
 * 负责管理用户登录状态、用户信息和认证操作
 */
export class UserManager {
  private static instance: UserManager | null = null;
  
  // 当前用户信息
  private currentUser: UserInfo | null = null;
  
  // 登录状态
  private isLoggedIn: boolean = false;
  
  private constructor() {}
  
  /**
   * 获取单例实例
   */
  public static getInstance(): UserManager {
    if (!UserManager.instance) {
      UserManager.instance = new UserManager();
    }
    return UserManager.instance;
  }
  
  /**
   * 执行华为账号一键登录
   * @returns 登录是否成功
   */
  async performQuickLogin(): Promise<boolean> {
    try {
      hilog.info(DOMAIN, TAG, '开始华为账号一键登录');
      
      // 创建授权请求
      const authRequest = new authentication.HuaweiIDProvider()
        .createAuthorizationWithHuaweiIDRequest();
      
      // 请求匿名手机号用于展示
      authRequest.scopes = ['quickLoginAnonymousPhone'];
      // 一键登录场景必须设置为false
      authRequest.forceAuthorization = false;
      // 用于防跨站点请求伪造
      authRequest.state = util.generateRandomUUID();
      
      const controller = new authentication.AuthenticationController();
      const response = await controller.executeRequest(authRequest);
      
      // 获取用户信息
      const authResponse = response as authentication.AuthorizationWithHuaweiIDResponse;
      
      // 验证state
      if (authResponse.state && authRequest.state !== authResponse.state) {
        hilog.error(DOMAIN, TAG, 'State验证失败');
        return false;
      }
      
      // 保存用户信息
      this.currentUser = {
        unionId: authResponse.data?.unionID || '',
        openId: authResponse.data?.openID || '',
        phoneNumber: authResponse.data?.extraInfo?.quickLoginAnonymousPhone as string
      };
      
      this.isLoggedIn = true;
      
      hilog.info(DOMAIN, TAG, '华为账号一键登录成功: %{public}s', 
        this.currentUser.unionId);
      
      return true;
    } catch (error) {
      const err = error as BusinessError;
      if (err.code === 1001502001) {
        hilog.info(DOMAIN, TAG, '用户未登录华为账号');
      } else {
        hilog.error(DOMAIN, TAG, '华为账号一键登录失败: %{public}s', 
          JSON.stringify(error));
      }
      return false;
    }
  }
  
  /**
   * 静默登录 - 不显示登录界面
   * 如果用户已登录华为账号且已授权，则自动登录
   * @returns 登录是否成功
   */
  async performSilentLogin(): Promise<boolean> {
    try {
      hilog.info(DOMAIN, TAG, '开始静默登录');
      
      // 创建登录请求
      const loginRequest = new authentication.HuaweiIDProvider()
        .createLoginWithHuaweiIDRequest();
      
      // 静默登录
      loginRequest.forceLogin = false;
      loginRequest.state = util.generateRandomUUID();
      
      const controller = new authentication.AuthenticationController();
      const response = await controller.executeRequest(loginRequest);
      
      const loginResponse = response as authentication.LoginWithHuaweiIDResponse;
      
      // 验证state
      if (loginResponse.state && loginRequest.state !== loginResponse.state) {
        hilog.error(DOMAIN, TAG, 'State验证失败');
        return false;
      }
      
      const credential = loginResponse.data;
      if (!credential) {
        hilog.error(DOMAIN, TAG, '未获取到用户凭证');
        return false;
      }
      
      // 保存用户信息
      this.currentUser = {
        unionId: credential.unionID || '',
        openId: credential.openID || ''
      };
      
      this.isLoggedIn = true;
      
      hilog.info(DOMAIN, TAG, '静默登录成功: %{public}s', 
        this.currentUser.unionId);
      
      return true;
    } catch (error) {
      const err = error as BusinessError;
      if (err.code === 1001502001) {
        hilog.info(DOMAIN, TAG, '用户未登录华为账号（静默登录）');
      } else {
        hilog.error(DOMAIN, TAG, '静默登录失败: %{public}s', 
          JSON.stringify(error));
      }
      return false;
    }
  }
  
  /**
   * 退出登录
   */
  async signOut(): Promise<void> {
    try {
      hilog.info(DOMAIN, TAG, '开始退出登录');
      
      // 清除用户信息
      this.currentUser = null;
      this.isLoggedIn = false;
      
      hilog.info(DOMAIN, TAG, '退出登录成功');
    } catch (error) {
      hilog.error(DOMAIN, TAG, '退出登录失败: %{public}s', 
        JSON.stringify(error));
    }
  }
  
  /**
   * 获取当前用户ID（用于数据隔离）
   * @returns 用户ID，未登录返回空字符串
   */
  getUserId(): string {
    return this.currentUser?.unionId || '';
  }
  
  /**
   * 获取当前用户信息
   */
  getUserInfo(): UserInfo | null {
    return this.currentUser;
  }
  
  /**
   * 检查是否已登录
   */
  isAuthenticated(): boolean {
    return this.isLoggedIn && this.currentUser !== null;
  }
  
  /**
   * 退出登录
   */
  async logout(): Promise<void> {
    try {
      // 创建取消授权请求
      const cancelRequest = new authentication.HuaweiIDProvider().createCancelAuthorizationRequest();
      cancelRequest.state = util.generateRandomUUID();
      
      // 创建认证控制器
      const controller = new authentication.AuthenticationController();
      
      // 执行取消授权
      await controller.executeRequest(cancelRequest);
      
      // 清除本地用户信息
      this.currentUser = null;
      this.isLoggedIn = false;
      
      hilog.info(DOMAIN, TAG, '退出登录成功');
    } catch (error) {
      const err = error as BusinessError;
      hilog.error(DOMAIN, TAG, '退出登录失败: %{public}s', err.message);
      
      // 即使退出失败，也清除本地状态
      this.currentUser = null;
      this.isLoggedIn = false;
    }
  }
  
  /**
   * 更新用户信息
   */
  updateUserInfo(info: Partial<UserInfo>): void {
    if (this.currentUser) {
      // ArkTS不支持spread操作符，逐个属性更新
      if (info.unionId !== undefined) {
        this.currentUser.unionId = info.unionId;
      }
      if (info.openId !== undefined) {
        this.currentUser.openId = info.openId;
      }
      if (info.phoneNumber !== undefined) {
        this.currentUser.phoneNumber = info.phoneNumber;
      }
      if (info.nickname !== undefined) {
        this.currentUser.nickname = info.nickname;
      }
      if (info.avatar !== undefined) {
        this.currentUser.avatar = info.avatar;
      }
    }
  }

  /**
   * 设置访客用户（后门入口）
   */
  setGuestUser(): void {
    this.currentUser = {
      unionId: 'guest_fish_001',
      openId: 'guest_fish_001',
      nickname: 'fish',
      phoneNumber: '🐟 访客模式'
    };
    this.isLoggedIn = true;
    hilog.info(DOMAIN, TAG, '访客用户登录成功: fish');
  }

  /**
   * 更新用户头像（本地路径）
   */
  updateAvatar(avatarPath: string): void {
    if (this.currentUser) {
      this.currentUser.avatar = avatarPath;
    }
  }
}
