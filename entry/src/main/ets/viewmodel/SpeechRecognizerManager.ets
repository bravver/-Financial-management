/**
 * 语音识别管理器
 * 用于将语音转换为文字，填入记账输入框
 */
import { speechRecognizer } from '@kit.CoreSpeechKit';
import { abilityAccessCtrl, bundleManager, common, Permissions } from '@kit.AbilityKit';

export class SpeechRecognizerManager {
  private static instance: SpeechRecognizerManager | null = null;
  private asrEngine: speechRecognizer.SpeechRecognitionEngine | null = null;
  private sessionId: string = 'speech_' + Date.now();
  private isListening: boolean = false;
  private resultCallback: ((text: string) => void) | null = null;
  private partialCallback: ((text: string) => void) | null = null;

  private constructor() {}

  static getInstance(): SpeechRecognizerManager {
    if (!SpeechRecognizerManager.instance) {
      SpeechRecognizerManager.instance = new SpeechRecognizerManager();
    }
    return SpeechRecognizerManager.instance;
  }

  /**
   * 检查是否有麦克风权限
   */
  static checkPermission(): boolean {
    const atManager = abilityAccessCtrl.createAtManager();
    const bundleInfo = bundleManager.getBundleInfoForSelfSync(bundleManager.BundleFlag.GET_BUNDLE_INFO_WITH_APPLICATION);
    const tokenID = bundleInfo.appInfo.accessTokenId;
    const result = atManager.checkAccessTokenSync(tokenID, 'ohos.permission.MICROPHONE');
    return result === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED;
  }

  /**
   * 请求麦克风权限
   */
  static async requestPermission(): Promise<boolean> {
    const atManager = abilityAccessCtrl.createAtManager();
    const context = getContext() as common.UIAbilityContext;
    const result = await atManager.requestPermissionsFromUser(context, ['ohos.permission.MICROPHONE']);
    return result.authResults.length > 0 && result.authResults[0] === 0;
  }

  /**
   * 初始化语音识别引擎
   */
  async init(): Promise<boolean> {
    if (this.asrEngine) {
      return true;
    }

    try {
      const extraParams: Record<string, Object> = { 'locate': 'CN', 'recognizerMode': 'short' };
      const initParams: speechRecognizer.CreateEngineParams = {
        language: 'zh-CN',
        online: 1,
        extraParams: extraParams
      };
      
      this.asrEngine = await speechRecognizer.createEngine(initParams);
      console.info('[SpeechRecognizer] 引擎初始化成功');
      return true;
    } catch (err) {
      console.error('[SpeechRecognizer] 引擎初始化失败:', JSON.stringify(err));
      return false;
    }
  }

  /**
   * 开始语音识别
   * @param onResult 最终结果回调
   * @param onPartial 实时结果回调（可选）
   */
  async startListening(onResult: (text: string) => void, onPartial?: (text: string) => void): Promise<boolean> {
    if (this.isListening) {
      console.warn('[SpeechRecognizer] 已在监听中');
      return false;
    }

    // 检查权限
    if (!SpeechRecognizerManager.checkPermission()) {
      const granted = await SpeechRecognizerManager.requestPermission();
      if (!granted) {
        console.error('[SpeechRecognizer] 未获得麦克风权限');
        return false;
      }
    }

    // 初始化引擎
    if (!this.asrEngine) {
      const inited = await this.init();
      if (!inited) {
        return false;
      }
    }

    this.resultCallback = onResult;
    this.partialCallback = onPartial || null;
    this.sessionId = 'speech_' + Date.now();

    // 设置监听器
    const _this = this;
    const listener: speechRecognizer.RecognitionListener = {
      onStart(sessionId: string, eventMessage: string) {
        console.info('[SpeechRecognizer] onStart:', sessionId, eventMessage);
        _this.isListening = true;
      },
      onEvent(sessionId: string, eventCode: number, eventMessage: string) {
        console.info('[SpeechRecognizer] onEvent:', sessionId, eventCode, eventMessage);
      },
      onResult(sessionId: string, result: speechRecognizer.SpeechRecognitionResult) {
        console.info('[SpeechRecognizer] onResult:', result.result, 'isFinal:', result.isFinal);
        if (result.isFinal && _this.resultCallback) {
          _this.resultCallback(result.result);
        } else if (!result.isFinal && _this.partialCallback) {
          _this.partialCallback(result.result);
        }
      },
      onComplete(sessionId: string, eventMessage: string) {
        console.info('[SpeechRecognizer] onComplete:', sessionId, eventMessage);
        _this.isListening = false;
      },
      onError(sessionId: string, errorCode: number, errorMessage: string) {
        console.error('[SpeechRecognizer] onError:', sessionId, errorCode, errorMessage);
        _this.isListening = false;
      }
    };

    this.asrEngine!.setListener(listener);

    // 开始监听
    const startParams: speechRecognizer.StartParams = {
      sessionId: this.sessionId,
      audioInfo: {
        audioType: 'pcm',
        sampleRate: 16000,
        soundChannel: 1,
        sampleBit: 16
      },
      extraParams: {
        'recognitionMode': 0,  // 实时录音识别
        'vadBegin': 2000,
        'vadEnd': 3000,
        'maxAudioDuration': 30000
      }
    };

    try {
      this.asrEngine!.startListening(startParams);
      console.info('[SpeechRecognizer] 开始监听');
      return true;
    } catch (err) {
      console.error('[SpeechRecognizer] startListening 失败:', JSON.stringify(err));
      return false;
    }
  }

  /**
   * 停止语音识别
   */
  stopListening(): void {
    if (!this.isListening || !this.asrEngine) {
      return;
    }
    try {
      this.asrEngine.finish(this.sessionId);
      this.isListening = false;
      console.info('[SpeechRecognizer] 停止监听');
    } catch (err) {
      console.error('[SpeechRecognizer] finish 失败:', JSON.stringify(err));
    }
  }

  /**
   * 取消语音识别
   */
  cancel(): void {
    if (!this.asrEngine) {
      return;
    }
    try {
      this.asrEngine.cancel(this.sessionId);
      this.isListening = false;
      console.info('[SpeechRecognizer] 取消识别');
    } catch (err) {
      console.error('[SpeechRecognizer] cancel 失败:', JSON.stringify(err));
    }
  }

  /**
   * 释放资源
   */
  shutdown(): void {
    if (this.asrEngine) {
      try {
        this.asrEngine.shutdown();
        this.asrEngine = null;
        this.isListening = false;
        console.info('[SpeechRecognizer] 引擎已释放');
      } catch (err) {
        console.error('[SpeechRecognizer] shutdown 失败:', JSON.stringify(err));
      }
    }
  }

  /**
   * 是否正在监听
   */
  getIsListening(): boolean {
    return this.isListening;
  }
}
