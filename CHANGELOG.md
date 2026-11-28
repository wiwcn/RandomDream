# Changelog

## 0.1.3 (2026-11-28)

### Fixed — 真机 native 库 dlopen 失败（真正根因）
- 0.1.2 的诊断日志（真机 LG G8 / 骁龙 855）显示 `native load FAILED:
  MNN_Express(UnsatisfiedLinkError): dlopen failed ...`。定位到 **C++ 运行库 ABI 冲突**：
  MNN 2.9.0 预编译 so 用 clang 14 / NDK r25 编译，依赖 TLS 符号 `__emutls_get_address`；
  而 APK 打包的是 Flutter/NDK r21（clang 9）的旧版 `libc++_shared.so`，不导出该符号，
  导致 `libMNN_Express.so` 加载失败 → 所有 native 后端不可用 → 没有任何可点击的推理后端。
- 修复：把 MNN 官方包自带的配套 `libc++_shared.so`（含 `__emutls_get_address`，双 ABI）
  纳入打包，作为 IMPORTED 目标由 CMake 链接；`ANDROID_STL` 改为 `none`，避免 AGP 再打
  入旧版造成重复/覆盖。已核验该新版 libc++ 导出 Flutter 所需的全部 C++ 符号，替换安全。
- `deviceCapabilities()` 在 native 失败时额外上报可用的 `demo_renderer`，避免设置页出现
  「零个可点后端」的死锁；native 一旦恢复即优先真实推理。
- 补上 `android.permission.SET_WALLPAPER`：真机日志显示 `WallpaperManager.setBitmap`
  被拒（`Access denied ... must have permission SET_WALLPAPER`），此前 Manifest 漏了该权限。
- 清理 native 构建缓存中的旧 so 残留。

## 0.1.2 (2026-11-28)

### Fixed — 真机始终走演示模式
- **根因**：capability 上报完全依赖 `System.loadLibrary` 静默成功；so 一旦加载失败，
  异常被 `catch (UnsatisfiedLinkError)` 吞掉 → capability 为空 → `InferenceEngineFactory`
  落到 `DemoInferenceEngine`，用户只看到演示渲染且无从得知原因。默认后端又设为未编译的
  `qnnNpu`，加剧混乱。
- `InferenceBridge` 改为按依赖顺序显式加载全部 native so，记录每个库的真实错误，并通过
  `diagnostic` 上报；`deviceCapabilities()` 在加载失败时仍返回 `mnn_cpu` 条目（标为不可用）
  并把错误写进 reason，UI/日志可见，不再静默退回演示。
- `InferenceEngineFactory.resolve()`：原生平台上即使 capability 缺失也尝试真引擎，演示渲染
  仅在用户明确选择或非原生平台时启用。`startInference` 改为透传 native 错误消息。
- 默认后端由 `qnnNpu` 改为 `mnnCpu`；`isDemo` 判定与后端优先级同步修正。
- 首页模型清单只把 **MNN** 包算作"已安装"（NPU `.dlc` 包需未编译的 QNN SDK，之前会被误判），
  未安装时明确显示「需下载 SD 1.5 · MNN」。

## 0.1.1 (2026-11-28)

### Added
- **后台模型下载**：Android 端新增前台服务 `ModelDownloadService`，下载在应用退到后台、
  Dart isolate 被挂起后仍继续；通知栏实时显示进度。文件沿用 `.part` + Range 断点续传，
  与原有 Dart 下载器共用目录布局。Dart 侧通过平台通道启动/查询/取消，桌面/Web 自动回退到
  内置下载器。
- **MNN 模型包扩到 6 个通用包 + 5 个风格包**：新增 taobao-mnn 通用版 / GPU 版、
  aibroapp 通用镜像、MNN 官方 OpenCL 独立包；5 个 `xororz/sd-mnn` 风格包由错误的
  NPU 后端修正为 MNN CPU 后端，归入「MNN · 风格」分组。市场总数 82 → 86。
  URL 均来自真实仓库并抽查可达。

### Fixed
- 修正骁龙代际：Hexagon V68 对应**骁龙 888 起**（此前误写 855；855/865 为 V66，
  属 SNPE 世代，不走 QNN HTP）。性能基线里的「骁龙 855 级别」与 minSdk 注释不变。

## 0.1.0 (2026-11-28) — 首个公开版本

首个公开发布版本，包含全部已实现能力：设备端 MNN SD 1.5 推理、9:16 竖屏壁纸、82 个模型包、
极简 Material You 界面，以及应用内调试日志系统。此前 1.x 为内部迭代序号，公开版本自 0.1.0 起。

### Added
- **应用内调试日志系统**，方便真机无 logcat 场景下排查原生推理崩溃。
  - `DebugLog` 单例：600 条内存环形缓冲 + 落盘到应用私有目录 `debug.log`，异步串行写入、
    2 MB 自动轮转，写日志失败绝不影响主流程。
  - `checkpoint()` 在关键操作前强制同步落盘：`await` 后才进入原生调用。即使随后
    SIGSEGV / OOM 闪退，磁盘上也会留下"崩溃前最后一步"。
  - 全局错误捕获：`FlutterError.onError` 与 `runZonedGuarded` 统一落库（Flutter 3.0 无
    `PlatformDispatcher.onError`，故采用 Zone 方案）。
  - 设置页新增「调试日志」入口：刷新、复制全部、系统分享导出（合并磁盘内容 + 内存缓冲）、
    清空、显示日志路径与大小。
  - native 层 `RD_LOG` 宏经 `__android_log_print` 输出，记录模型发现、后端、latent 形状、
    各推理阶段与成功/失败，logcat 中按 tag `RandomDream` 过滤。
- 通过 `FileProvider` 分享 `debug.log`，附 `file_paths.xml` 与 `proguard-rules.pro`
  （保留 JNI 类/方法，避免 R8 混淆反射回调）。

### Notes
- 参考 pocket-chat 踩坑记录收敛 JNI 风险：固定 JNI 函数名（非反射注册）本身较稳，
  仍补 keep 规则；native 阶段打点对应到 `RD_LOG`。

## 1.6.0 (2026-11-28)

### Added
- **9:16 竖屏壁纸**。此前生成固定 512×512 方形，不适合手机壁纸。现在输出尺寸由请求
  驱动：native `pipeline.run()` 接收 width/height，按 8 对齐后动态构造
  `{1,4,H/8,W/8}` latent，并打开 `Module::Config.shapeMutable` 允许会话按新形状重算。
- 生成页新增尺寸选择（紧凑 Chip）：576×1024（9:16 竖屏，默认）、512×512（方形）、
  448×800（轻量竖屏）。选择存入 `AppSettings.imageWidth/imageHeight`，随设置持久化。
- 演示渲染器同步支持非正方形输出（ celestial body / 天气 / 颗粒按宽高比例绘制）。
- logcat（tag `RandomDream`）输出 `output WxH -> latent ...`，便于真机核对实际 latent 尺寸。

### Changed
- MNN 运行时入库路径由 `jniLibs/<abi>` 改为 `cpp/mnn/libs/<abi>`（文档同步）。

## 1.5.0 (2026-11-28)

### Added
- **MNN 端侧扩散渲染器真正接入**。此前 `generate()` 调用的是不存在的 `sdcpp_generate`，
  默认 APK 不编译 native 库，所有生成都走演示渲染器——下载的模型一个都用不上。本次把
  MNN 官方 SD 1.5 pipeline（text_encoder → unet → vae_decoder）编译进 APK：
  - 随包分发 MNN 2.9.0 运行时（`libMNN` / `libMNN_Express` / `libMNNOpenCV`），CPU 与 GPU 两种 ABI；
  - 自写 CLIP byte-level BPE 分词器，直接读模型包的 `vocab.json` + `merges.txt`
    （3.6.2 官方 pipeline 需要拿不到的 `tokenizer.mtok`，故采用 2.9.0 pipeline + 自写分词适配）；
  - native 层自动在 `models/` 下定位已下载的 `SD 1.5 · MNN` 包，支持显式路径与 `general/` 子目录；
  - 后端可切 CPU / OpenCL，进度回调贯通，可取消。
- 设备能力上报改为真实反映：MNN CPU / GPU 可用时不报演示模式。

### Changed
- 默认构建即带 native 推理；`flutter build apk -PdisableNativeInference` 可构建纯演示版。
- NDK/CMake 补齐（NDK 21.1.6352462、CMake 3.18.1），国内镜像下载。

## 1.4.0 (2026-11-28)

### Added
- **模型市场扩到 82 个包**，等于 Local Dream 的全部发布包：SD 1.5 NPU 20 个风格包
  （Anything V5、ChilloutMix、Absolute Reality、QteaMix…）、SD 1.5 CPU 5 个 zip、
  SDXL NPU 46 个（含 DMD2 加速版）、Anima Turbo NPU 9 个，加上 MNN 官方 CPU / OpenCL
  两个逐文件包。条目全部指向真实仓库，体积取仓库 API 的字节数。
- 模型页按分组展示（`MNN` / `SD 1.5 · NPU` / `SD 1.5 · CPU` / `SDXL · NPU` / `Anima · NPU`），
  顶部加搜索框，82 条也能一眼找到。
- 构建：`distributionUrl` 指向腾讯 Gradle 镜像；`android/build.gradle` 与全局
  `init.gradle` 加入阿里云 Maven 镜像，`flutter build apk` 可在国内网络下完成。

### Changed
- 模型卡片的许可标签去掉（各模型条款不同，统一写在 `docs/MODEL_PACKAGES.md`），副行只留「体积 · 后端」。

## 1.3.0 (2026-11-28)

### Changed
- **文案去繁从简**：删掉全部副标题、说明句、参数清单与页脚标语，界面只保留「名词 + 取值」。
  行标题压到 4 字以内（主屏幕 / 锁屏 / 仅充电 / 间隔 / 负向），状态用两字词
  （已设置 / 未设置 / 已安装 / 可选 / 不可用）。
- **首页改为设置流程**：不再是仪表盘。自上而下是预览、`1 下载模型` → `2 设置提示词` 两行状态、
  `生成壁纸` 按钮；勾选表示已完成，右侧两字表示当前状态，点击直接跳到对应页签。
- 创作页更名为「提示词」，只留两个输入框与后端列表；输出尺寸、步数、种子、内存等参数行移出页面。
- 模型页去掉每个包的介绍段落、标签 chip 与存储路径；模型名成为卡片标题，副行只有「体积 · 后端 · 许可」。
- 设置页所有描述行改为右侧取值，滑块独立成行，去掉关于页的设备信息与页脚。
- 底部导航：梦境 → 开始，创作 → 提示词。
- 后端标签归一：`NPU 推理` / `CPU 推理` / `GPU 推理` / `Metal 推理` / `演示模式`。

## 1.2.0 (2026-11-28)

### Changed
- **界面按 GPT Mobile 源码逐值重写**（`presentation/theme`、`presentation/common`、
  `ui/home`、`ui/setting`），旧 UI 代码未保留：主题、组件、五个页面全部重建。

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
