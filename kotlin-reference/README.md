# Kotlin 参考实现

这里放的是**纯 Kotlin** 版本的等价实现，用于研究对照。

主项目用的是 **Flutter + MethodChannel** 架构，
Kotlin 只做 `MethodChannel → JNI` 的桥。

但如果你只想写原生 Android 应用，可以直接用这里的代码，
不需要 Flutter。

## 文件

```
NativeMc.kt       JNI 声明（与主项目相同）
MainActivity.kt   纯 Kotlin Activity 版本（不含 Flutter）
```

## 用纯 Kotlin 的话

```kotlin
// 1. 初始化
NativeMc.init(mc = 21, seed = 0L, dim = NativeMc.DIM_OVERWORLD)

// 2. 查群系
val biome = NativeMc.getBiomeAt(x = 0, z = 0, scale = 4, y = 63)
val name  = NativeMc.biomeName(biome)
val color = NativeMc.biomeColor(biome)

// 3. 批量生成（地图渲染用）
val arr = NativeMc.genBiomes(x = -64, z = -64, w = 128, h = 128, scale = 4, y = 63)
// arr[y * w + x] = 群系 ID

// 4. 找结构
val hits = NativeMc.findStructuresNearby(type = 6, centerRx = 0, centerRz = 0, radius = 10, maxCount = 48)
// hits = [x1,z1, x2,z2, ...]

// 5. 史莱姆
val slime = NativeMc.genSlimeChunks(cx0 = -16, cz0 = -16, w = 32, h = 32)
// slime[j * w + i] = 1 表示史莱姆区块
```

## 为什么主项目用 Flutter

| 维度 | Kotlin + Compose | Flutter |
|---|---|---|
| JNI 直连 | ✓ 无中间层 | 要过 MethodChannel |
| 跨平台 | ✗ 只有 Android | ✓ 理论可移植 |
| UI 热重载 | ✗ | ✓ |
| 包体积 | 更小 | 大 ~10MB |
| 地图渲染 | Canvas 原生 | CustomPainter |

**主项目选 Flutter 是因为哥哥想要跨平台潜力。
如果你只要 Android，Kotlin 版更直接。**

## 结构对照

| 功能 | Flutter 版 | Kotlin 版 |
|---|---|---|
| JNI 声明 | `NativeMc.kt` | 相同 |
| 平台桥 | `MainActivity.kt`（MethodChannel）| 直接调用 |
| Dart 桥 | `lib/core/native_mc.dart` | 不需要 |
| 状态 | `lib/state/app_state.dart` | ViewModel |
| 地图渲染 | `lib/ui/widgets/biome_map.dart` | Canvas in Compose |

## 注意

这里的 `MainActivity.kt` 是**独立版本**（不继承 FlutterActivity）。
主项目正在用的版本在 `android/app/src/main/kotlin/`。
