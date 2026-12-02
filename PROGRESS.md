# MinecraftAllInOne 开发进度

**最后更新**：2026-12-03 00:00
**状态**：已开源 → https://github.com/cloudylynx/minecraftallinone

---

## ✅ 已完成（Android 14 虚拟机实测）

### 核心能力

```
✓ 2D 生物群系地图渲染（CustomPainter + ui.Image）
✓ 拖动 / 缩放
✓ 31 种结构查找，批量 JNI，±10 region 约 55ms
✓ 结构标记绘制到地图
✓ 史莱姆区块叠加（半透明绿）
✓ 21 个游戏版本（1.7 ~ 1.21.6 + 26.20~26.60）
✓ 主世界 / 下界 / 末地
✓ Material 3 深色主题
```

### 技术栈

```
Flutter (Dart)      UI + 渲染
Kotlin              MethodChannel 桥
C / JNI             mc_jni.c 244 行，11 个函数
cubiomes            地形算法（MIT，18,192 行）
```

### 三个 ABI

```
arm64-v8a     1.1 MB
armeabi-v7a   1.1 MB
x86_64        1.2 MB
```

### 构建验证

```
✓ native/build.sh 自动找 NDK，三 ABI 全过
✓ flutter build apk --release → 52.8 MB
✓ release 包实机运行正常
```

---

## 📋 待做

```
□ 深浅色主题切换（现在固定深色）
□ iOS 支持（Flutter 结构，理论可行）
```

## ✅ v1.2 新增（2026-12-03）

```
✓ 3D 地形视图        等轴测投影，48×48 格，用手指拖动旋转、双指缩放
✓ 高度夸张滑块       0.3× ~ 3.0× 可调
✓ 2D/3D 切换         右上角图标一键切换
```

**3D 实现说明**：
- 用 cubiomes 的 `mapApproxHeight()` 拿真实地表高度
- 自己实现等轴测投影（不引 3D 引擎，包体积不变）
- 每格画顶面 + 侧面，按深度排序绘制
- 性能：48×48 = 2304 格，一次渲染约 30~80ms

## ✅ v1.1 新增（2026-12-03）

```
✓ 结构专属图标      31 种结构各用 Material Icon，不再是红圆点
✓ 坐标显示 + 跳转    底部坐标条，点击弹跳转对话框
✓ 生物群系图例      可折叠，显示当前地图上的群系及颜色
✓ 保存截图          导出 PNG 到外部存储，文件名含种子和时间
✓ 群系名中文化      64 条映射（森林/平原/白桦森林/河流/热带草原...）
```

---

## 🔧 踩过的坑（给别人省时间）

| 坑 | 现象 | 解法 |
|---|---|---|
| `genBiomes` 返回 null | 批量生成失败 | 返回值是**成功=0，失败=非零** |
| `MC_1_21_5` 未定义 | 编译错误 | 实际枚举名 `MC_1_21_50` |
| `MC_1_15` 不存在 | 编译错误 | 1.15 无地形变化，cubiomes 跳过 |
| `validPos()` 不存在 | 编译错误 | 用 `isViableStructurePos()` |
| `biome2str` 找不到 | 编译错误 | 在 `util.h` 不在 `biomes.h` |
| GestureDetector 红屏 | `onPanUpdate` + `onScaleUpdate` 冲突 | scale 是 pan 超集，只用 scale |
| 卡在「正在初始化」 | `_boot` 只加载版本没应用种子 | 补 `applySeed()` |
| `biomenoise.c` 缺 `limits.h` | 主机编译失败 | 补 `#include <limits.h>` |
| NDK 24 编译失败 | `label followed by declaration` | 用 NDK 26+ 或加 `-std=gnu11 -Wno-c23-extensions` |
| 史莱姆区块竖条纹 | chunk ↔ scale 换算错 | scale=4 时 1 chunk = 4 scale 单位 |
| 图层开关不生效 | 只 setState 没通知地图 | 加 `notifyListeners()` |
| 图例不显示 | `updateLegend` 没 notifyListeners | 加通知 + 图例监听 state |
| 地图盖住种子栏 | CustomPaint 默认不裁剪 | 用 `ClipRect` 包住 |
| `Icons.tower` / `Icons.portal` 不存在 | compile error | 换 `Icons.visibility` / `door_front_door` |
| 3D 视图黑屏 | `Cannot get size during build` | initState 里读 context.size 太早，改 postFrameCallback |
| 3D 格子有锯齿缝隙 | 抗锯齿导致相邻边不重合 | 顶面外扩 0.02 格 + 去掉 stroke 边框 |

---

## 📐 关键数据

```
cubiomes 源码      18,192 行
JNI 桥             244 行
Dart 代码          约 900 行（5 个文件）
Kotlin 代码        约 200 行（2 个文件）
版本支持           21 个
结构类型           31 种
群系数量           53+ 种
release APK        52.8 MB
```

---

## 🎯 下一步优先级

1. **结构专属图标** —— 用户体验提升最大
2. **坐标显示 + 跳转** —— 基本可用性
3. **群系图例** —— 看懂地图必须
4. 3D 地形 —— 工作量最大

