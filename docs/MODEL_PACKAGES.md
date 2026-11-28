# 模型包规范

## 目录

```
Android:  <app-private>/files/models/
iOS:      ~/Documents/randomdream/
输出目录: <app-private>/files/wallpapers/
```

## 支持格式

| 扩展名 | 格式 | 后端 |
| --- | --- | --- |
| `.mnn` | Alibaba MNN | `mnn_cpu` / `mnn_gpu` |
| `.dlc` | Qualcomm QNN | `qnn_npu` |
| `.mlmodelc` | Core ML | `metal_gpu`（预留） |

## 内置市场（86 个包）

市场数据在 `lib/data/models/market_model.dart`，每个条目都指向真实仓库，体积取自仓库 API 的
字节数，不做估算。

| 分组 | 数量 | 来源仓库 | 后端 | 体积 | 适用设备 |
| --- | --- | --- | --- | --- | --- |
| `MNN` | 6 | `MNN/*`、`taobao-mnn/*`、`aibroapp/*`（魔搭 / HF-Mirror） | `mnn_cpu` / `mnn_gpu` | 1.10 GB | 全部 ARM64 |
| `MNN · 风格` | 5 | `xororz/sd-mnn`（HF-Mirror） | `mnn_cpu` | 1.11–1.12 GB | 全部 ARM64 |
| `SD 1.5 · NPU` | 20 | `xororz/sd-qnn`（HF-Mirror） | `qnn_npu` | 0.92–1.09 GB | Hexagon V68+（骁龙 888 起） |
| `SDXL · NPU` | 46 | `xororz/sdxl-qnn`（HF-Mirror） | `qnn_npu` | 3.21–3.50 GB | 骁龙 8 Gen 3+ |
| `Anima · NPU` | 9 | `xororz/anima-qnn`（HF-Mirror） | `qnn_npu` | 3.99–4.52 GB | 骁龙 8 Gen 3+ |

SD 1.5 的 20 个风格包与 Local Dream 提供的一致：Absolute Reality、Anything V5、ChilloutMix、
CrossKemono 2.5、CuteYukiMix、Dark Sushi V4、DreamShaper V8、HyperSpire V5、
MajicMix Realistic V7、MeinaMix V12、Mistoon Anime V3、NAI Anime V2、NeverEnding Dream v1.22、
QteaMix、Realisian V6、Realistic Vision Hyper、SweetMix V22 Flat、Counterfeit V3.0、
SuperInvincible v2、Unstable Illusion。

`xororz/*` 的分发单位是单个 zip（内含 QNN 上下文二进制与 MNN 图），下载后由原生层在首次加载时
解压到 `models/<id>/`；`MNN/*` 是逐文件包，可直接 mmap，不需要解压。

许可：`MNN/*` 为 Apache-2.0；`xororz/*` 各模型沿用原始权重条款（多为 CreativeML OpenRAIL-M），
应用内不重复展示，以下载页对应仓库的声明为准。

## 导入

1. 在设置页点击「导入本地模型包」；
2. 通过系统文件选择器选择文件（当前版本为平台通道接口，文件选择器 UI 在路线图中）；
3. 应用将文件复制到私有 `models/` 目录并刷新能力列表。

## 建议

- 优先选择 SD1.5 系列的 W8 量化模型，体积与速度的平衡点最好。
- 固定 512×512 输入可获得最稳定的 NPU 性能。
- 模型权重使用 mmap 映射，首次冷启动会有页载入开销，属正常现象。
- 请遵守每个模型自身的许可证；本项目不分发任何模型权重。
