import { loginComponentManager, LoginWithHuaweiIDButton } from '@kit.AccountKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { router } from '@kit.ArkUI';
import { UserManager } from '../../model/UserManager';

const DOMAIN = 0xF000;
const TAG = 'LoginPage';

@Entry
@Component
struct LoginPage {
  @State quickLoginAnonymousPhone: string = '';
  @State isSelected: boolean = false;
  @State isLoading: boolean = false;
  
  // 华为账号用户认证协议链接
  private static USER_AUTHENTICATION_PROTOCOL: string =
    'https://privacy.consumer.huawei.com/legal/id/authentication-terms.htm?code=CN&language=zh-CN';
  
  // 隐私文本
  privacyText: loginComponentManager.PrivacyText[] = [
    { text: '已阅读并同意', type: loginComponentManager.TextType.PLAIN_TEXT },
    { text: '《用户服务协议》', tag: '用户服务协议', type: loginComponentManager.TextType.RICH_TEXT },
    { text: '《隐私协议》', tag: '隐私协议', type: loginComponentManager.TextType.RICH_TEXT },
    { text: '和', type: loginComponentManager.TextType.PLAIN_TEXT },
    { text: '《华为账号用户认证协议》', tag: '华为账号用户认证协议', type: loginComponentManager.TextType.RICH_TEXT },
    { text: '。', type: loginComponentManager.TextType.PLAIN_TEXT }
  ];
  
  // 登录按钮控制器
  controller: loginComponentManager.LoginWithHuaweiIDButtonController =
    new loginComponentManager.LoginWithHuaweiIDButtonController()
      .setAgreementStatus(loginComponentManager.AgreementStatus.NOT_ACCEPTED)
      .onClickLoginWithHuaweiIDButton(async (error: BusinessError | undefined,
        response: loginComponentManager.HuaweiIDCredential) => {
        if (error) {
          this.handleError(error);
          return;
        }
        
        if (response) {
          hilog.info(DOMAIN, TAG, '华为账号登录成功');
          // 登录成功，跳转到首页
          router.replaceUrl({
            url: 'view/pages/HomePage'
          });
        }
      })
      .onClickEvent((error: BusinessError, clickEvent: loginComponentManager.ClickEvent) => {
        if (error) {
          hilog.error(DOMAIN, TAG, 'onClickEvent error: %{public}s', JSON.stringify(error));
        }
      });
  
  aboutToAppear() {
    // 获取匿名手机号用于展示
    this.getAnonymousPhone();
  }
  
  async getAnonymousPhone() {
    try {
      const success = await UserManager.getInstance().performQuickLogin();
      if (success) {
        const userInfo = UserManager.getInstance().getUserInfo();
        this.quickLoginAnonymousPhone = userInfo?.phoneNumber || '';
      }
    } catch (error) {
      hilog.error(DOMAIN, TAG, '获取匿名手机号失败: %{public}s', JSON.stringify(error));
    }
  }
  
  handleError(error: BusinessError) {
    hilog.error(DOMAIN, TAG, '登录失败: %{public}s', JSON.stringify(error));
    
    let message = '登录失败，请重试';
    if (error.code === 1001502001) {
      message = '请先登录华为账号';
    } else if (error.code === 1001502005) {
      message = '网络异常，请检查网络连接';
    } else if (error.code === 1005300001) {
      message = '请先同意用户协议';
    }
    
    AlertDialog.show({
      message: message,
      alignment: DialogAlignment.Center,
      confirm: {
        value: '确定',
        action: () => {}
      }
    });
  }
  
  build() {
    Column() {
      // 顶部返回按钮
      Row() {
        Button({ type: ButtonType.Normal }) {
          Image($r('sys.media.ohos_ic_compnent_titlebar_back'))
            .width(20)
            .height(20)
            .fillColor($r('sys.color.ohos_id_color_titlebar_icon'))
        }
        .width(36)
        .height(36)
        .backgroundColor(Color.Transparent)
        .onClick(() => {
          router.back();
        })
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 8, bottom: 8 })
      
      // 应用图标和名称
      Column() {
        Image($r('sys.media.ohos_ic_public_voice'))
          .width(48)
          .height(48)
          .fillColor($r('sys.color.ohos_id_color_primary'))
          .margin({ top: 32 })
        
        Text('记账本')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .margin({ top: 12 })
        
        Text('轻松管理您的日常收支')
          .fontSize(13)
          .fontColor($r('sys.color.ohos_id_color_text_secondary'))
          .margin({ top: 6 })
      }
      .width('100%')
      
      // 手机号展示
      if (this.quickLoginAnonymousPhone) {
        Column() {
          Text(this.quickLoginAnonymousPhone)
            .fontSize(24)
            .fontWeight(FontWeight.Medium)
            .fontColor($r('sys.color.ohos_id_color_text_primary'))
          
          Text('华为账号绑定号码')
            .fontSize(12)
            .fontColor($r('sys.color.ohos_id_color_text_secondary'))
            .margin({ top: 6 })
        }
        .margin({ top: 36 })
      }
      
      // 一键登录按钮
      Column() {
        LoginWithHuaweiIDButton({
          params: {
            style: loginComponentManager.Style.BUTTON_RED,
            extraStyle: {
              buttonStyle: new loginComponentManager.ButtonStyle().loadingStyle({
                show: this.isLoading
              }).buttonSize({ height: 40 })
            },
            borderRadius: 20,
            loginType: loginComponentManager.LoginType.QUICK_LOGIN,
            supportDarkMode: true,
            verifyPhoneNumber: true
          },
          controller: this.controller
        })
      }
      .constraintSize({ maxWidth: 280 })
      .width('100%')
      .margin({ top: 40 })
      
      // 其他登录方式（后门入口）
      Button('🐟 访客模式体验')
        .constraintSize({ maxWidth: 280 })
        .width('100%')
        .height(36)
        .fontSize(14)
        .fontColor($r('sys.color.ohos_id_color_text_primary'))
        .backgroundColor($r('sys.color.ohos_id_color_button_normal'))
        .margin({ top: 12 })
        .onClick(() => {
          // 后门：设置访客用户 fish，跳过华为登录
          UserManager.getInstance().setGuestUser();
          hilog.info(DOMAIN, TAG, '访客模式登录，直接跳转首页');
          router.replaceUrl({
            url: 'view/pages/HomePage'
          });
        })
      
      // 隐私协议
      Row() {
        Checkbox({ name: 'privacyCheckbox', group: 'privacyCheckboxGroup' })
          .width(16)
          .height(16)
          .select(this.isSelected)
          .onChange((value: boolean) => {
            this.isSelected = value;
            if (value) {
              this.controller.setAgreementStatus(loginComponentManager.AgreementStatus.ACCEPTED);
            } else {
              this.controller.setAgreementStatus(loginComponentManager.AgreementStatus.NOT_ACCEPTED);
            }
          })
        
        Text() {
          ForEach(this.privacyText, (item: loginComponentManager.PrivacyText) => {
            if (item.type === loginComponentManager.TextType.PLAIN_TEXT && item.text) {
              Span(item.text)
                .fontSize(11)
                .fontColor($r('sys.color.ohos_id_color_text_secondary'))
            } else if (item.type === loginComponentManager.TextType.RICH_TEXT && item.text) {
              Span(item.text)
                .fontSize(11)
                .fontColor($r('sys.color.ohos_id_color_text_primary'))
                .onClick(() => {
                  hilog.info(DOMAIN, TAG, '点击协议: %{public}s', item.tag);
                  // TODO: 跳转到协议页面
                })
            }
          }, (item: loginComponentManager.PrivacyText, index: number) => index.toString())
        }
        .layoutWeight(1)
        .margin({ left: 6 })
      }
      .constraintSize({ maxWidth: 280 })
      .width('100%')
      .margin({ top: 20 })
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('sys.color.ohos_id_color_background'))
  }
}
