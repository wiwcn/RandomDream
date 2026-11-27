# 贡献指南

## 开发环境

- Flutter 3.0+ / Dart 2.17+
- Android Studio 与 Android SDK（构建原生推理时需 NDK + CMake）

## 提交前检查

```bash
flutter analyze
flutter test
dart format lib test
```

## 约定

- Dart 层零第三方依赖；新增依赖前请说明必要性。
- 平台通道方法需在 `docs/ARCHITECTURE.md` 表格中登记。
- 所有平台调用必须失败软降级，不能让 UI 因缺少插件而崩溃。
- 不提交模型二进制文件与密钥文件。

## 提交信息

使用 conventional commits：`feat: ...` / `fix: ...` / `docs: ...` / `refactor: ...`。
