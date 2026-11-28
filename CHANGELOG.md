# Changelog

## 1.2.0 (2026-11-28)

### Changed
- **界面按 GPT Mobile 源码逐值重写**（`presentation/theme`、`presentation/common`、
  `ui/home`、`ui/setting`），旧 UI 代码未保留：主题、组件、五个页面全部重建。
- 全部颜色改为从 `Color.kt` 逐字拷贝，承载于 `AppPalette`（`ThemeExtension`），
  绕开 Flutter 3.0 缺少 `ColorScheme.surfaceContainer*` 的限制。
- 组件按 Compose 原尺寸复刻：`SettingsSection`（16 dp 边距 / 20 dp 圆角 / `titleSmall` 标题）、
  `SettingItem`（56 / 72 dp 行高、24 dp 图标、16 dp 内距）、`DestinationCard`（20 dp 内距）、
  `EmptyErrorState`（24 dp 内距、`headlineSmall`）、`PrimaryLongButton`（56 dp）。
- 字阶使用 Material 3 默认规范（`headlineLarge` 32 / `headlineMedium` 28 / `bodyLarge` 16 /
  `bodyMedium` 14 / `labelMedium` 12），不再手写字号。

### Fixed
- 截图渲染分辨率错误：此前以 1080×1920 作为**逻辑**尺寸出图，导致所有元素相对屏幕
  只有正常大小的 1/3，比例失衡。现按 393×852 dp @3x 输出 1179×2556。
- 图标全部渲染为方块：headless 渲染器缺少 Material Icons 字体，现于截图管线注入
  `MaterialIcons-Regular.otf`，并注入 Noto Sans CJK SC 解决中文豆腐块。
- 阴影在截图里变成黑色实心描边（`debugDisableShadows` 默认开启），截图时关闭。
- 首页主操作被 FAB 遮挡状态列表：改为卡片下方 56 dp 全宽主按钮。

## 1.1.0 (2026-11-27)

### Added
- Material You 配色与五页签导航（梦境 / 创作 / 画廊 / 模型 / 设置）。
- 模型市场：魔搭 ModelScope 默认源、断点续传下载、自定义仓库。

## 1.0.0 (2026-11-27)

### Added
- Flutter Material Design 3 四页签界面：壁纸 / 创作 / 历史 / 设置。
- 上下文提示词注入：天气、时间、季节、气温、气氛标签。
- 确定性演示渲染器，未安装模型时仍可完整体验生成与替换流程。
- 去重守卫：最近 32 张签名滑动窗口，种子碰撞自动顺延。
- `AppController` 统一状态层，设置与历史经平台通道持久化。
- Android 平台通道：能力探测、设备信息、壁纸替换、设置读写、模型导入、夜间调度。
- C++ JNI 适配层：`mmap` 模型映射、MNN/QNN/sd.cpp 可选后端。
- iOS 平台通道：本地存储与 Metal/Core ML 预留接口。
- 后台夜间充电调度：闹钟 → 条件检查 → 原生生成 + 壁纸替换。

### Notes
- 扩散模型管道未内置，需自行导入模型包并启用原生构建。
- iOS 不提供第三方改壁纸 API，设置为「保存到照片」引导（路线图）。
