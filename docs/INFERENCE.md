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
| `mnn_adapter.h/.cpp` | `MappedModel`（mmap）、后端探测、生成入口、取消标志 |
| `random_dream_jni.cpp` | JNI 桥接，请求 JSON 解析与异常转换 |
| `CMakeLists.txt` | 可选后端开关 |

默认编译产物只是一个可工作的 JNI 桥：探测返回 `false`，`generate()` 返回明确错误。启用 `RD_ENABLE_SDCPP` 并链接扩散管道后，`sdcpp_generate()` 被调用，返回生成文件路径。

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
| 输出分辨率 | 512×512 |
| 采样步数 | 20（演示渲染器忽略） |
| 模型内存上限 | ≤ 2048 MB |
| 调度时机 | 23:00–06:00 且充电 |
