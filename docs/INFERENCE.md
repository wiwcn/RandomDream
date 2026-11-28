# 推理层设计

RandomDream 的推理层参考了 Local Dream 的**双后端思路**（QNN NPU + MNN CPU/GPU），但为独立实现，未使用其代码。

## 后端优先级

```
QNN NPU (Hexagon V68+)  →  MNN CPU (NEON, W8)  →  MNN GPU (Vulkan/OpenCL)  →  Demo Renderer
```

- **QNN 路径**：W8A16 静态量化，固定 512×512 形状，适合 SD1.5 级模型。要求骁龙 8 Gen 3 及以上才能跑 SDXL。
- **MNN 路径**：W8 动态量化，支持 128/256/384/512 多分辨率，是通用回退。
- **Metal 路径**：接口已定义在 `InferenceBackend.metalGpu`，等待 iOS/macOS 实现。

## C++ 适配层

`android/app/src/main/cpp/`：

| 文件 | 职责 |
| --- | --- |
| `mnn_adapter.h/.cpp` | 后端探测、模型发现、生成入口、取消标志 |
| `pipeline/pipeline.cpp` | MNN Stable Diffusion 1.5 推理（text_encoder → unet → vae_decoder） |
| `pipeline/clip_tokenizer.cpp` | CLIP BPE 分词，读取模型包的 `vocab.json` + `merges.txt` |
| `random_dream_jni.cpp` | JNI 桥接，请求 JSON 解析与异常转换 |
| `CMakeLists.txt` | 链接预编译 MNN 运行时 |

**真渲染器已接入（默认编译）**。MNN 运行时以预编译 `.so` 形式随 APK 分发（位于
`src/main/cpp/mnn/libs/<abi>/`，由 CMake 链接打包，来自 MNN 2.9.0 Android 包），native 层
直接调用 MNN 官方 SD 1.5 pipeline 出图，不再依赖任何外部 SDK。模型发现逻辑会在 `models/` 下
定位已下载的 `MNN/stable-diffusion-v1-5-mnn` 包（自动识别 `general/` 子目录）。

**输出尺寸由请求驱动**：`pipeline.run()` 接收 width/height，按 8 对齐（SD latent 为像素
1/8）后动态构造 `{1,4,H/8,W/8}` latent；`Module::Config.shapeMutable = true` 允许会话
按新形状重算。生成页提供三种预设：576×1024（9:16 竖屏，默认）、512×512（方形）、
448×800（轻量竖屏）。logcat 中检索 `RD: output` 可确认真机实际采用的 latent 尺寸。

- `mnn_cpu`：ARM NEON，通用后端，默认可用；
- `mnn_gpu`：OpenCL / Vulkan，设置中可切换；
- 设备未安装模型时，native 返回明确错误，Dart 层据此提示用户先下载模型。

若需构建无 native 依赖的演示版：`flutter build apk --release -PdisableNativeInference`。

## 为什么默认不捆绑模型

1. 模型许可证各异，随 APK 分发会带来合规风险；
2. 2 GiB 级模型会让安装包失去意义；
3. 用户可按设备能力选择 SD1.5 / SDXL / 量化变体。

## 调度策略

后台生成遵循保守策略，默认关闭。开启后可叠加三重约束：

- `onlyWhenCharging`：仅充电时运行；
- `onlyAtNight`：仅设定的夜间窗口运行；
- 电量低于 15% 且未充电时跳过。

原生侧使用 `AlarmManager.setInexactRepeating` 每日唤醒，具备 Doze 友好性。

## 性能建议

| 项目 | 推荐值 |
| --- | --- |
| 输出分辨率 | 576×1024（9:16 竖屏）/ 512×512 方形 / 448×800 轻量竖屏 |
| 采样步数 | 20（演示渲染器忽略） |
| 模型内存上限 | ≤ 2048 MB |
| 调度时机 | 23:00–06:00 且充电 |
