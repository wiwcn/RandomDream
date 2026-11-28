# RandomDream

**每次点亮屏幕，都是一张只属于此刻、且不会重复的壁纸。**

RandomDream 是一款完全在设备端推理的壁纸应用。它把你的提示词与当下的**天气、时间、季节**组合成上下文提示词，在手机本地生成图像，并自动替换主屏幕 / 锁屏壁纸。没有云端请求，没有账号，生成结果不离开设备。

> 状态：**v0.1.1 — 9:16 竖屏壁纸 + 应用内调试日志 + 后台模型下载 + MNN 端侧扩散渲染器 + 86 个模型包 + 极简 Material You 界面**。
> 安装 `SD 1.5 · MNN` 模型包后，壁纸由设备端的 Stable Diffusion 1.5 模型真实生成；未安装时回退到演示渲染器。

## 界面截图

界面按 [GPT Mobile](https://github.com/Taewan-P/gpt_mobile) 的 Compose 源码逐值复刻：同一套
Material Theme Builder 配色、同一套 12 / 20 / 28 dp 圆角、同一套 Material 3 字阶。
逐项对照见 [docs/UI.md](docs/UI.md)。

| 开始 | 提示词 |
| --- | --- |
| ![开始页](screenshots/01_home.png) | ![提示词页](screenshots/02_create.png) |

| 画廊 | 模型市场 |
| --- | --- |
| ![画廊页](screenshots/03_history.png) | ![模型市场页](screenshots/04_models.png) |

| 设置 | 深色模式 |
| --- | --- |
| ![设置页](screenshots/05_settings.png) | ![深色模式](screenshots/06_home_dark.png) |

截图由 `test/screenshots_test.dart` 在 393 × 852 dp @3x 下生成（1179 × 2556 px），无真机也可以复现。

---

## 目录

- [核心特性](#核心特性)
- [工作方式](#工作方式)
- [支持的设备与后端](#支持的设备与后端)
- [快速开始](#快速开始)
- [原生推理构建](#原生推理构建)
- [模型包](#模型包)
- [架构](#架构)
- [调试日志](#调试日志)
- [隐私设计](#隐私设计)
- [路线图](#路线图)
- [许可证与致谢](#许可证与致谢)

---

## 核心特性

| 特性 | 说明 |
| --- | --- |
| **端侧生成** | 全部推理在本机完成。默认零网络依赖，联网仅用于可选天气数据。 |
| **永不重复** | `UniquenessGuard` 用「种子 + 提示词 + 上下文」签名维护最近 32 张的去重窗口，碰撞时自动顺延种子。 |
| **上下文注入** | 春/夏/秋/冬、清晨/正午/黄金时刻/夜晚、晴雨雪、气温，自动拼接到提示词尾部。 |
| **Material Design 3** | Flutter + MD3 主题，适配深色模式，五页签：开始 / 提示词 / 画廊 / 模型 / 设置。 |
| **开放推理后端** | 优先骁龙 Hexagon NPU（QNN），回退 MNN CPU / GPU；预留 Apple Silicon Metal。 |
| **低内存设计** | 模型权重通过 `mmap` 映射，不复制进 Java 堆；默认 576×1024 竖屏 / 20 步，可切方形或轻量竖屏，适配 6 GiB 内存设备。 |
| **夜间充电调度** | 可限制为「深夜 + 充电 + 电量高于 15%」时才在后台生成，避免打扰与耗电。 |
| **开箱即用** | 未安装模型时自动切换确定性演示渲染器，UI 与壁纸自动化流程完整可体验。 |

## 工作方式

```
你写的提示词  +  天气 / 时间 / 季节  →  上下文提示词
                    ↓
       后端选择：QNN NPU → MNN CPU/GPU → 演示渲染
                    ↓
              生成 576×1024 竖屏图像（可选方形 / 轻量竖屏）
                    ↓
        去重校验 → 写入应用私有目录 → WallpaperManager 替换壁纸
```

一次完整生成会记录：最终提示词、种子、后端、上下文快照与耗时，可在历史页随时重新应用。

## 支持的设备与后端

| 后端 | 平台 | 状态 | 备注 |
| --- | --- | --- | --- |
| MNN CPU (ARM NEON) | Android | **已接入** | SD 1.5 pipeline 编入 APK，随 `MNN/stable-diffusion-v1-5-mnn` 模型出图 |
| MNN GPU (Vulkan/OpenCL) | Android | 已接入 | 设置中可切换；设备无对应驱动时回退 CPU |
| Qualcomm Hexagon NPU (QNN) | Android | 适配层就绪 | 需 QNN SDK 与 `.dlc` 模型；Hexagon V68+（骁龙 888 起） |
| Apple Silicon Metal / Core ML | iOS / macOS | 预留 | iOS 不提供第三方改壁纸 API，仅保留推理接口 |
| 演示渲染器 | 全部 | **可用** | 未安装模型时的确定性程序化绘制 |

> 真渲染器基于 MNN 官方 SD 1.5 pipeline（MNN 2.9.0 运行时）+ 自写 CLIP BPE 分词器，
> 直接读取模型包的 `vocab.json` + `merges.txt` + `*.mnn`。详见 [docs/INFERENCE.md](docs/INFERENCE.md)。

> 参考基线：骁龙 855 / 麒麟 980 / 天玑 800 级别设备，2 GiB 以内模型，576×1024 竖屏输出（生成页可切 512×512 方形或 448×800 轻量竖屏）。竖屏 latent 更大、耗时更长，低内存设备建议选轻量竖屏。实际速度取决于模型结构与量化方式。

## 快速开始

```bash
git clone https://github.com/wiwcn/RandomDream.git
cd RandomDream
flutter pub get
flutter analyze          # No issues found
flutter test             # All tests passed
flutter run              # 桌面/移动均可，演示渲染器开箱可用
```

打包（不含原生推理库，体积最小）：

```bash
flutter build apk --release
```

### 构建提速（国内网络）

`android/gradle/wrapper` 与 `android/build.gradle` 已经指向腾讯 Gradle 镜像和阿里云 Maven 镜像，
但 Flutter 引擎产物仍走 `storage.googleapis.com`，需要额外一个环境变量：

```bash
export FLUTTER_STORAGE_BASE_URL=https://storage.flutter-io.cn
flutter build apk --release --target-platform android-arm,android-arm64
```

只出 ARM 包约 12 MB；`flutter build apk --release` 会附带 x86_64（模拟器用）。

## 原生推理构建

默认构建**已包含** C++ / MNN 推理桥接层与 2.9.0 运行时（CPU + GPU 两种 ABI）。
如需构建不含 native 库的纯演示版（体积最小、无需 NDK）：

```bash
flutter build apk --release -PdisableNativeInference
```

安装 NDK 与 CMake 后，CMake 选项：

| 选项 | 默认 | 说明 |
| --- | --- | --- |
| `RD_ENABLE_MNN` | OFF | 启用 MNN，通过 `MNN_ROOT` 指定头文件与库路径 |
| `RD_ENABLE_QNN` | OFF | 启用 Qualcomm QNN 后端 |
| `RD_ENABLE_SDCPP` | OFF | 链接外部扩散管道（如 stable-diffusion.cpp） |

未链接任何扩散管道时，原生层返回明确错误，Dart 层自动回退到演示渲染器，不会崩溃。

## 模型包

模型二进制**不随 APK 分发**，由用户自行导入，以遵守各模型自身的许可证：

- Android：应用私有目录 `files/models/`，支持 `.mnn` / `.dlc`
- iOS：`Documents/randomdream/`，预留 `.mlmodelc`
- 通过平台通道 `importModel` 导入；设置页提供入口说明
- 内置市场 86 个包（MNN 通用/GPU 6 个 + MNN 风格 5 个 + SD 1.5 QNN 20 个 + SDXL QNN 46 个 + Anima 9 个），
  详见 [docs/MODEL_PACKAGES.md](docs/MODEL_PACKAGES.md)

下载走 Android 前台服务：点击下载后可退到后台或锁屏，通知栏实时显示进度，进程被系统回收后仍继续；
文件以 `.part` + Range 断点续传，恢复后接着传。桌面/Web 自动回退到应用内下载器。

## 架构

```mermaid
flowchart LR
    UI[Flutter MD3 UI] --> C[AppController]
    C --> EX[ContextEnricher]
    EX --> W[Weather Provider]
    C --> U[UniquenessGuard]
    C --> F[InferenceEngineFactory]
    F --> N[MNN / QNN Bridge]
    F --> D[Demo Renderer]
    N --> O[mmap Model]
    C --> WP[WallpaperService]
    WP --> S[WallpaperManager]
    C --> SCH[InferenceScheduler]
    SCH --> J[Night / Charging Job]
```

详细设计见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)、[docs/INFERENCE.md](docs/INFERENCE.md) 与
[docs/UI.md](docs/UI.md)（界面逐值对照）。

## 调试日志

真机脱离 logcat 也能排查：设置 → 关于 → **调试日志**。日志写入应用私有目录 `debug.log`，
内存保留最近 600 条，落盘文件超过 2 MB 自动轮转。启动、配置、下载、推理与错误路径均已埋点；
在关键操作（进入原生推理、下载、替换壁纸）前会 `checkpoint()` 同步落盘，即使随后 native 崩溃，
重新打开应用也能看到「崩溃前最后一步」。页面支持刷新、复制全部、系统分享导出（FileProvider）
与清空。native 层日志可用 `adb logcat -s RandomDream` 实时查看。

## 隐私设计

- 提示词、参考图、生成图像全部保存在应用私有目录。
- 天气是**唯一**可选联网项，使用免密钥的 Open-Meteo，且 30 分钟缓存一次；关闭后完全离线。
- 不采集设备标识、不上传生成记录、不接入任何分析 SDK。
- 权限按需申请：粗略位置（可选天气）、通知（后台任务）、忽略电池优化（可选）。

## 路线图

- [ ] 接入 stable-diffusion.cpp 作为默认扩散管道
- [ ] MNN Vulkan / OpenCL GPU 后端实装
- [ ] iOS Core ML + Metal 后端（壁纸改为「保存到照片」引导）
- [ ] 系统文件选择器导入模型包
- [ ] 参考图 img2img / 局部重绘
- [ ] 锁屏小组件与锁屏直达入口

## 许可证与致谢

- 本项目代码采用 [MIT License](LICENSE)。
- 架构思路参考 [Local Dream](https://github.com/xororz/local-dream) 的 **QNN + MNN 双后端设计**。该项目采用 **CC BY-NC 非商业许可**，因此 RandomDream **未复制、未修改、未分发其任何代码**，而是独立实现适配层。
- [Alibaba MNN](https://github.com/alibaba/MNN) — Apache-2.0。
- Qualcomm AI Engine Direct SDK — 受高通许可条款约束，需自行获取。
- [Open-Meteo](https://open-meteo.com/) — 免密钥天气数据。
- Flutter / Material Design 3 — BSD-3-Clause。

详见 [NOTICE.md](NOTICE.md)。
