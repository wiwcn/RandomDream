# 界面规范：与 GPT Mobile 的逐项对照

RandomDream 的界面不是「参考风格」，而是按 [GPT Mobile](https://github.com/Taewan-P/gpt_mobile)
的源码逐文件、逐数值搬运到 Flutter。本文记录每个数值的出处，便于后续修改时不跑偏。

- 参考仓库：`Taewan-P/gpt_mobile`（Kotlin / Jetpack Compose / Material 3）
- 参考版本：`main` 分支，`app/src/main/kotlin/dev/chungjungsoo/gptmobile/`
- 移植目标：Flutter 3.0 / Dart 2.17，零第三方依赖

## 1. 颜色

来源：`presentation/theme/Color.kt`（Material Theme Builder 导出，无动态取色）。

| 角色 | 浅色 | 深色 |
| --- | --- | --- |
| primary | `#1A6B51` | `#8AD6B6` |
| onPrimary | `#FFFFFF` | `#003828` |
| primaryContainer | `#A6F2D2` | `#00513C` |
| onPrimaryContainer | `#002116` | `#A6F2D2` |
| secondary | `#4C6359` | `#B3CCBF` |
| secondaryContainer | `#CEE9DB` | `#354B41` |
| background / surface | `#F5FBF5` | `#0F1512` |
| onSurface | `#171D1A` | `#DEE4DF` |
| onSurfaceVariant | `#404944` | `#BFC9C2` |
| outline | `#707974` | `#89938D` |
| outlineVariant | `#BFC9C2` | `#404944` |
| surfaceContainerLow | `#EFF5F0` | `#171D1A` |
| surfaceContainer | `#E9EFEA` | `#1B211E` |
| surfaceContainerHigh | `#E4EAE4` | `#252B28` |
| surfaceContainerHighest | `#DEE4DF` | `#303633` |
| error | `#BA1A1A` | `#FFB4AB` |

Flutter 3.0 的 `ColorScheme` 既没有 `surfaceContainer*` 字段，构造器也缺
`outlineVariant`，因此全部 34 个角色放在 `AppPalette extends ThemeExtension` 里，
UI 通过 `context.palette.surfaceContainerLow` 读取。`ColorScheme` 只保留旧组件
（`NavigationBar`、`Switch`、`ElevatedButton` 等）需要的字段。

## 2. 形状与字阶

`AppShapes`（`Theme.kt`）：

| 名称 | 圆角 | 用途 |
| --- | --- | --- |
| small | 12 dp | 选择项、chip |
| medium | 20 dp | 卡片、分组容器、Dialog 内元素 |
| large | 28 dp | 底部弹层、壁纸预览 |

`AppTypography` 是 `Typography()` 默认值，即 Material 3 标准字阶；Flutter 侧同样不覆盖字号，
只做颜色与字体族的 `apply`：

| 样式 | 字号 / 行高 | 用途 |
| --- | --- | --- |
| headlineLarge | 32 / 40 | 首页主张（`ChatsTitle` 同款） |
| headlineMedium | 28 / 36 | 页面大标题（`LargeTopAppBar` 展开态） |
| headlineSmall | 24 / 32 | 空状态标题、弹层标题 |
| titleMedium | 16 / 24 | 卡片标题、表单分组标题 |
| bodyLarge | 16 / 24 | 列表行主文字、输入框 |
| bodyMedium | 14 / 20 | 说明文字、卡片描述 |
| bodySmall | 12 / 16 | 辅助说明 |
| labelLarge | 14 / 20 | 按钮文字 |
| labelMedium | 12 / 16 | 导航标签、状态标签 |
| labelSmall | 11 / 16 | chip、角标 |

## 3. 组件对照

| Compose（gpt_mobile） | Flutter（本项目） | 关键数值 |
| --- | --- | --- |
| `SettingsSection` | `SettingsSection` | 外层 16 dp；标题 `titleSmall` + `onSurfaceVariant` + 上下 8 dp；容器 `surfaceContainerLow` + 20 dp |
| `SettingItem`（`ListItem`） | `SettingItem` | 单行 56 dp / 双行 72 dp；左右 16 dp、上下 12 dp；图标 24 dp + 16 dp 间距；尾部箭头 24 dp |
| `DestinationCard` | `DestinationCard` | 内距 20 dp；`titleMedium` + 4 dp + `bodyMedium`；选中 `secondaryContainer` |
| `RadioItem` | `RadioRow` | 最小 56 dp；左右 20 dp、上下 12 dp；Radio 与文字 12 dp |
| `EmptyErrorState` | `EmptyState` | 内距 24 dp；`headlineSmall` + 8 dp + `bodyMedium`；按钮最小高 48 dp、最宽 360 dp |
| `PrimaryLongButton` | `PrimaryButton` | 高 56 dp、全宽、胶囊形 |
| `LargeTopAppBar` | `PageHeader`（28 dp 标题 + 48 dp 操作行 + 16 dp 边距） | 标题 `headlineMedium`，操作图标 24 dp / 触控区 48 dp |
| `ExtendedFloatingActionButton` | 首页改用 56 dp 内联主按钮 | 见第 5 节说明 |
| `ModalBottomSheet` | `showModalBottomSheet` | 顶部 28 dp 圆角；内容左右 16 dp |

## 4. 图标

全部使用 Material Icons（`Icons.*`），与 Compose 的 `Icons.Filled/Outlined/Rounded` 一一对应：

| 位置 | Compose | Flutter |
| --- | --- | --- |
| 底部导航 - 开始 | `Icons.AutoAwesome` | `Icons.play_circle_outline` / `play_circle` |
| 底部导航 - 提示词 | `Icons.Edit` | `Icons.short_text` |
| 底部导航 - 画廊 | `Icons.PhotoLibrary` | `Icons.photo_library_outlined` / `photo_library` |
| 底部导航 - 模型 | `Icons.Inventory2` | `Icons.inventory_2_outlined` / `inventory_2` |
| 底部导航 - 设置 | `Icons.Settings` | `Icons.settings_outlined` / `settings` |
| 设置 / 搜索 | `Icons.Outlined.Settings` | `Icons.settings_outlined` |
| 列表箭头 | `ic_round_arrow_right` | `Icons.chevron_right` |
| 添加 | `Icons.Filled.Add` | `Icons.add` |
| 下载 | `Icons.Filled.Download` | `Icons.download` |
| 删除 | `Icons.Outlined.Delete` | `Icons.delete_sweep_outlined` |
| 关闭 | `Icons.Rounded.Close` | `Icons.close` |

尺寸统一 24 dp；`IconButton` 触控区 48 dp、内距 12 dp。

## 5. 与原项目的差异

只有三处，均为产品结构差异，不是风格差异：

1. **底部导航**：原项目是 `NavHost` 栈式导航（聊天列表 → 详情），RandomDream 是五个平级页签，
   因此用 Material 3 `NavigationBar`（高 80 dp、指示器 `secondaryContainer`、图标 24 dp、标签 `labelMedium`）。
2. **首页主操作**：原项目用 `ExtendedFloatingActionButton` 因为列表可无限滚动；RandomDream 首页
   只有一屏，FAB 会遮住状态卡片，改为预览卡下方 56 dp 全宽主按钮，位置与 `PrimaryLongButton` 一致。
3. **首页是流程，不是仪表盘**：新用户必须先有模型、再有提示词才能生成，因此首页只放三件事——
   预览、`下载模型` / `设置提示词` 两行状态、一个 `生成壁纸` 按钮。状态用勾选和右侧取值表达，
   不再写说明句。

## 5.1 文案规范

界面文案只保留「名词 + 取值」，不写解释：

- 行标题 ≤ 4 字（`主屏幕`、`锁屏`、`仅充电`、`间隔`、`负向`）。
- 状态用两字词（`已设置` / `未设置`、`已安装` / `可选`、`不可用`）。
- 不使用副标题、辅助说明、空状态长句；页面标题下不加一行描述。
- 例外：删除、清空等不可逆操作保留一句后果说明（≤ 15 字）。

## 6. 截图管线

`test/screenshots_test.dart` 负责出图：

- 逻辑尺寸 393 × 852 dp，`devicePixelRatio = 3` → 输出 1179 × 2556 px
  （此前错误地以 1080 × 1920 作为逻辑尺寸，所有元素只占应有的 1/3，故比例失衡）。
- 依次注入 `MaterialIcons-Regular.otf`（否则全部图标是方块）与 Noto Sans CJK SC
  （否则中文是豆腐块）；字体从系统 `.ttc` 提取为单 face：

```bash
mkdir -p /tmp/rd-fonts
python3 - <<'PY'
from fontTools.ttLib import TTCollection
TTCollection('/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc').fonts[2] \
    .save('/tmp/rd-fonts/NotoSansCJKsc-Regular.otf')
PY
flutter test test/screenshots_test.dart
```

- 截图期间关闭 `debugDisableShadows`，否则 elevation 阴影会被画成黑色实心描边。
