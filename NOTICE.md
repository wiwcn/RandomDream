# NOTICE

## 本项目

RandomDream 源代码采用 MIT License，见 [LICENSE](LICENSE)。

## 参考项目（未复用代码）

- **Local Dream** — https://github.com/xororz/local-dream
  - 许可：CC BY-NC（非商业）
  - 用途：仅参考其「QNN NPU + MNN CPU/GPU 双后端」架构思路。
  - 声明：RandomDream 未复制、修改或分发该项目的任何源代码、资源或模型。

## 第三方组件

| 组件 | 许可 | 用途 |
| --- | --- | --- |
| Flutter / Material Design 3 | BSD-3-Clause | UI 框架 |
| Alibaba MNN | Apache-2.0 | 可选推理后端（不随默认构建分发） |
| Qualcomm AI Engine Direct (QNN) | 高通专有许可 | 可选 NPU 后端（需自行获取） |
| Open-Meteo | CC BY 4.0 / 服务条款 | 可选天气数据源 |
| Kotlin / Android SDK | Apache-2.0 | 平台层 |
| stable-diffusion.cpp（可选） | MIT | 可选扩散管道（不随默认构建分发） |

模型权重由用户自行导入，RandomDream 不分发任何模型文件，也不对模型许可证负责。
