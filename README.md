# MinecraftAllInOne

> 我的世界种子地图查看器 —— 完全离线的 Android App
>
> 输入种子，查看任意版本的生物群系地图、结构坐标、史莱姆区块。

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android)](https://www.android.com)

---

## 功能

- **生物群系地图** —— 拖动/缩放浏览，支持主世界 / 下界 / 末地
- **结构查找** —— 31 种结构（村庄、要塞、远古城市、试炼密室…），一次扫描 21×21 区域约 55ms
- **史莱姆区块** —— 半透明叠加显示
- **21 个游戏版本** —— 1.7 ~ 1.21.6，含 26.20~26.60
- **完全离线** —— 地形算法本地运行，不联网
- **Material 3** —— 跟随系统深/浅色

## 截图

> 待补充

## 技术架构

```
┌─────────────────────────────────────────┐
│  Flutter (Dart)                         │
│  ├── 地图渲染  CustomPainter + ui.Image │
│  ├── 状态管理  ChangeNotifier            │
│  └── 平台桥    MethodChannel            │
├─────────────────────────────────────────┤
│  Kotlin (Android)                       │
│  └── NativeMc.kt  ← JNI 声明            │
├─────────────────────────────────────────┤
│  C (JNI 桥 + cubiomes)                  │
│  ├── mc_jni.c      244 行，11 个函数    │
│  └── cubiomes      18,192 行（MIT）     │
└─────────────────────────────────────────┘
```

**为什么用 cubiomes？**

cubiomes 是一个 C 库，精确复现了 Minecraft 的地形生成算法——
不是「估算」或「近似」，而是逐位对齐官方实现。
它支持从 Beta 1.7 到最新的所有版本，且只有 MIT 授权限制。

## 构建

### 依赖

- Flutter 3.x
- Android SDK（compileSdk 36）
- Android NDK（r24+，用于编译 cubiomes）

### 步骤

```bash
# 1. 编译 native 库（cubiomes → libmcjni.so）
./native/build.sh

# 2. 编译 APK
flutter build apk --release
```

`build.sh` 会自动找 NDK。找不到时手动指定：

```bash
NDK=/path/to/ndk ./native/build.sh
```

产物会输出到 `android/app/src/main/jniLibs/<abi>/`，支持：

```
arm64-v8a      现代手机
armeabi-v7a    老设备
x86_64         模拟器
```

## 项目结构

```
minecraftallinone/
├── lib/
│   ├── core/
│   │   ├── native_mc.dart      # JNI 桥（Dart 侧）
│   │   └── structures.dart     # 31 种结构定义
│   ├── state/
│   │   └── app_state.dart      # 全局状态
│   └── ui/
│       ├── pages/map_page.dart      # 主页面
│       └── widgets/biome_map.dart   # 地图渲染
├── android/app/src/main/
│   ├── kotlin/.../NativeMc.kt       # JNI 声明
│   ├── kotlin/.../MainActivity.kt   # MethodChannel
│   └── jniLibs/<abi>/libmcjni.so    # 编译产物（不入库）
├── native/
│   ├── mc_jni.c       # JNI 桥（C 侧）
│   └── build.sh       # 编译脚本
├── third_party/
│   └── cubiomes/      # cubiomes 源码（MIT）
└── THIRD-PARTY-LICENSES/
    └── cubiomes-LICENSE.txt
```

## JNI 接口

| 方法 | 签名 | 说明 |
|---|---|---|
| `init` | `(IJI)Z` | 初始化：(mc版本, seed, 维度) → 成功? |
| `getBiomeAt` | `(IIII)I` | 查单点群系 |
| `genBiomes` | `(IIIIII)[I` | 批量生成群系 |
| `biomeName` | `(I)Ljava/lang/String;` | 群系英文名 |
| `biomeColor` | `(I)I` | 群系 ARGB 颜色 |
| `getStructurePos` | `(III)[J` | 查单个 region 的结构 |
| `findStructuresNearby` | `(IIIII)[J` | 批量找（环形扫描+去重）|
| `isViableStructure` | `(III)Z` | 结构能否生成 |
| `isSlimeChunk` | `(II)Z` | 单区块史莱姆判定 |
| `genSlimeChunks` | `(IIII)[B` | 批量史莱姆 |
| `versionCount/Name/Id` | — | 版本列表 |

## 坐标约定

cubiomes 的 `Range.scale`：

| scale | 含义 |
|---|---|
| 1 | 方块（1:1）|
| 4 | 4×4 方块（Minecraft 默认群系尺度）|
| 16 | 1 chunk |
| 64 | 4×4 chunk |
| 256 | 1 region |

本 App 用 `scale=4`：1 个格 = 4 方块，1 chunk = 4 个格。

## 已知限制

- **只有 2D 地图** —— 3D 地形尚未实现
- **只支持 Android** —— Flutter 项目结构，理论可移植 iOS
- **结构图标是圆点** —— 还没做各结构的专属图标
- **没有存档导入** —— 需要手动输入种子

## 致谢

本项目的地形生成算法来自 **[cubiomes](https://github.com/Cubitect/cubiomes)**
（MIT License, Copyright © 2020 Cubitect）及其 Bedrock 分支
[cubiomes-bedrock](https://github.com/FragrantResult186/cubiomes-bedrock)。

没有它，这个项目不可能存在。

## 许可证

[MIT](LICENSE) © 2026 cloudylynx

---

**免责声明**：本项目与 Mojang / Microsoft 无关，
"Minecraft" 是 Mojang Studios 的商标。
