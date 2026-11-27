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

## 导入

1. 在设置页点击「导入本地模型包」；
2. 通过系统文件选择器选择文件（当前版本为平台通道接口，文件选择器 UI 在路线图中）；
3. 应用将文件复制到私有 `models/` 目录并刷新能力列表。

## 建议

- 优先选择 SD1.5 系列的 W8 量化模型，体积与速度的平衡点最好。
- 固定 512×512 输入可获得最稳定的 NPU 性能。
- 模型权重使用 mmap 映射，首次冷启动会有页载入开销，属正常现象。
- 请遵守每个模型自身的许可证；本项目不分发任何模型权重。
