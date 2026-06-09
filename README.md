# Hamous 智能记账

## 📝 项目简介
Hamous 是一款基于 HarmonyOS 开发的智能记账应用，集成 AI 智能分类、语音记账、消费洞察等功能，帮助用户轻松管理日常收支，实现智能化财务管理。

## ✨ 主要功能
- **AI 智能分类** - 基于关键词匹配自动识别交易类别（餐饮、交通、购物等），支持自定义分类管理
- **语音记账** - 支持语音输入快速添加交易记录，解放双手提升效率
- **预算管理** - 设置月度预算，实时追踪各分类支出占比，超支预警提醒
- **统计分析** - 饼图展示支出分布，折线图追踪消费趋势，多维度数据可视化
- **AI 消费洞察** - 智能分析消费习惯，生成个性化财务建议报告
- **用户管理** - 支持用户登录、个人资料编辑、头像设置
- **周期账单** - 管理定期支出（房租、订阅等），自动提醒续费
- **数据持久化** - 本地数据库存储，支持数据备份与恢复

## 🚀 如何运行
1. 确保已安装 DevEco Studio（推荐 4.0 及以上版本）
2. 克隆或下载本项目到本地
3. 使用 DevEco Studio 打开项目目录
4. 等待项目依赖自动下载完成（oh_modules）
5. 连接 HarmonyOS 模拟器或真机设备
6. 点击运行按钮启动应用

### 环境要求
- HarmonyOS SDK: API 10+
- Node.js: 14.x 及以上
- DevEco Studio: 4.0+

### 权限说明
应用需要以下权限：
- `ohos.permission.MICROPHONE` - 语音记账功能
- `ohos.permission.INTERNET` - 网络访问
- `ohos.permission.GET_NETWORK_INFO` - 网络状态
- `ohos.permission.READ_IMAGEVIDEO` - 用户头像设置

## 📁 项目结构
```
entry/src/main/ets/
├── ai/                    # AI 相关模块
│   ├── KeywordClassifier  # 关键词分类器
│   ├── NNClassifier       # 神经网络分类器
│   └── InsightGenerator   # 消费洞察生成器
├── model/                 # 数据模型层
│   ├── Transaction        # 交易记录模型
│   ├── Category           # 分类模型
│   ├── Budget             # 预算模型
│   ├── DatabaseHelper     # 数据库操作
│   └── UserManager        # 用户管理
├── view/                  # 视图层
│   ├── pages/             # 页面组件
│   │   ├── HomePage       # 首页
│   │   ├── AddTransactionPage  # 添加交易
│   │   ├── BudgetPage     # 预算管理
│   │   ├── StatsPage      # 统计分析
│   │   ├── LoginPage      # 登录页
│   │   └── UserProfilePage # 个人中心
│   └── components/        # 公共组件
│       ├── PieChart       # 饼图组件
│       ├── LineChart      # 折线图组件
│       └── ...
├── viewmodel/             # 视图模型层
└── common/                # 公共工具
    ├── constants          # 常量定义
    └── utils              # 工具函数
```

## 📄 许可证
本项目采用 MIT 许可证。

---

> 💡 本项目为课程作业项目，建议在模拟器中运行体验。
