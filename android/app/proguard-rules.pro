# JNI 桥接保护（参考 pocket-chat 的踩坑报告：R8 混淆会移除/改名 JNI 依赖的方法）。
# 当前 release 未启用 minify，但保留规则，一旦开启混淆也不会破坏 native 调用。

# native 方法本身默认会被 -keepclasseswithmembernames 保留，这里显式保护桥接类。
-keep class com.randomdream.random_dream.InferenceBridge { *; }
-keep class com.randomdream.random_dream.RandomDreamPlugin { *; }

# JNI 导出函数名依赖完整类名与方法名，禁止混淆/优化。
-keepclasseswithmembernames class * {
    native <methods>;
}

# 若将来新增通过 JNI 反射回调的方法（如进度回调），务必在此 keep 其接口与实现，
# 否则 release 包会出现 "load 成功但 generate 崩溃" 的诡异现象。
