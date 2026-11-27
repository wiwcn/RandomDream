# RandomDream 架构设计

## 分层

```
lib/
├── core/            常量与 Result 类型
├── data/
│   ├── models/      请求、上下文、记录、设置、模型描述、后端能力
│   └── repositories/ 设置与历史持久化（经平台通道）
├── services/
│   ├── platform/    MethodChannel 门面，失败自动降级
│   ├── context/     天气 / 季节 / 时段上下文注入
│   ├── inference/   引擎抽象、工厂、MNN 桥接、演示渲染、后台调度
│   └── wallpaper/   去重守卫与壁纸应用
├── state/           AppController（ChangeNotifier）
└── ui/              MD3 主题、四个页面、通用组件
```

## 关键设计决策

### 1. 零第三方 Dart 依赖
只依赖 Flutter SDK。理由：端侧隐私应用的可审计性优先；避免依赖版本与 Dart 2.17 兼容风险；平台能力统一走 MethodChannel。

### 2. 失败软降级
`RandomDreamPlatform._invoke` 捕获 `MissingPluginException` 与 `PlatformException`，返回 `null`。上层据此切换到内存存储与演示渲染。任何设备、任何平台都能启动并完整体验流程。

### 3. 后端选择策略
`InferenceEngineFactory.resolve()`：

1. 若用户首选后端可用 → 使用它；
2. 否则按能力报告中的顺序取第一个可用后端；
3. 都没有 → 演示渲染器。

### 4. 去重
签名 = `seed + composedPrompt + width + height + season + timeOfDay + weatherCondition`。最近 32 个签名保存在滑动窗口；种子碰撞时线性探测下一个值。因为上下文会随时间/天气变化，相同提示词也不会得到相同签名。

### 5. 后台生成
- Dart 侧：`InferenceScheduler` 按设置间隔驱动演示循环；
- 原生侧：`NightChargeScheduler` 设置每日 RTC 闹钟 → `NightGenerationReceiver` 检查充电/电量/夜间窗口 → `BackgroundGenerationService` 在原生线程完成推理与壁纸替换，**不唤醒 Flutter engine**。

### 6. 模型内存
C++ 层用 `mmap(PROT_READ, MAP_PRIVATE)` 映射模型文件，`MappedModel` 的析构负责 `munmap`。权重全程不进入 Java 堆；配合 512×512 输出与 2 GiB 内存上限，覆盖骁龙 855 / 麒麟 980 / 天玑 800 级别设备。

## 平台通道方法

| 方法 | 说明 |
| --- | --- |
| `getDeviceCapabilities` | 返回可用后端列表 |
| `getDeviceInfo` | 机型 / SoC / 充电状态 / 电量 |
| `getStorageDirectory` | 应用私有输出目录 |
| `getCurrentLocation` | 可选粗略定位 |
| `readSetting` / `writeSetting` | JSON 字符串读写 |
| `startInference` / `cancelInference` | 推理控制 |
| `setWallpaper` | 目标：1 主屏 / 2 锁屏 / 3 全部 |
| `listModels` / `importModel` | 模型包管理 |
| `scheduleNightJob` | 夜间调度策略 |
| `requestIgnoreBatteryOptimizations` | 电池优化白名单 |
