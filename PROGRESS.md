# MinecraftAllInOne 开发进度

**最后更新**：2026-12-03 00:00

---

## ✅ 已跑通（在 Android 14 虚拟机实测）

```
✓ cubiomes 交叉编译（arm64-v8a / armeabi-v7a / x86_64 三个 ABI）
✓ JNI 桥 244 行，封装 11 个函数
✓ Flutter ← MethodChannel → Kotlin → JNI → cubiomes 全链路
✓ 群系查询 getBiomeAt
✓ 批量生成 genBiomes（32×32 一次约 5ms）
✓ 群系名称/颜色映射
✓ 结构查找 getStructurePos
✓ 史莱姆区块 isSlimeChunk
✓ 版本列表 21 个（1.7 ~ 1.21.6 + 26.20~26.60）
✓ 2D 群系地图渲染（CustomPainter + ui.Image）
✓ 拖动/缩放
✓ MD3 界面
```

**实测截图**：种子 0 的地图正常显示森林/平原/河流/沙漠。

---

## 📋 待做

```
□ 结构图标绘制（找到的结构画在地图上）
□ 史莱姆区块叠加显示
□ 坐标显示 + 跳转
□ 生物群系图例
□ 保存/分享截图
□ 深色/浅色主题切换
□ 3D 地形（最难，最后做）
```

---

## 🔧 踩过的坑

| 坑 | 现象 | 解法 |
|---|---|---|
| `genBiomes` 返回 null | 批量生成失败 | 返回值是**成功=0，失败=非零**，我一开始写反了 |
| `MC_1_21_5` 未定义 | 编译错误 | 实际枚举名是 `MC_1_21_50` |
| `MC_1_15` 不存在 | 编译错误 | 1.15 没有地形变化，cubiomes 跳过 |
| `validPos()` 不存在 | 编译错误 | 用 `isViableStructurePos()` |
| `biome2str` 找不到 | 编译错误 | 在 `util.h` 不在 `biomes.h` |
| GestureDetector 报错 | 界面变红屏 | `onPanUpdate` + `onScaleUpdate` 不能共存 |
| `_boot` 不调 applySeed | 卡在「正在初始化」 | 加载版本后必须应用一次种子 |
| `biomenoise.c` 缺 `limits.h` | 主机编译失败 | 补 `#include <limits.h>` |

---

## 📐 关键数据

```
cubiomes 源码      18,192 行（.c）
JNI 桥             244 行
libmcjni.so        arm64 1.1M / x86_64 1.2M / arm 1.1M
Dart 代码          约 700 行（4 个文件）
版本支持           21 个（1.7 ~ 26.60）
结构类型           31 种实际可用
群系数量           53+ 种
```

---

## 🎯 下一步

1. 结构图标绘制
2. 史莱姆区块叠加
3. 推 GitHub

