import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../core/native_mc.dart';
import '../../state/app_state.dart';

/// 3D 地形视图 —— 等轴测（isometric）投影
///
/// 为什么不用 3D 引擎：
///   1. 不引入 openGL / 三方库，包体积小
///   2. 等轴测投影对「看地形起伏」这个需求足够
///   3. 每格画一个「顶面 + 侧面」的六边形柱，性能可控
///
/// 渲染流程：
///   ① JNI 拿高度（genHeights）
///   ② 逐格算屏幕坐标（等轴测变换）
///   ③ 按 y 排序后画（远的先画）
///   ④ 每格画：顶面菱形 + 左侧暗面 + 右侧亮面
class Terrain3DView extends StatefulWidget {
  const Terrain3DView({super.key});

  @override
  State<Terrain3DView> createState() => Terrain3DViewState();
}

class Terrain3DViewState extends State<Terrain3DView> {
  final _st = AppState.I;

  Float32List? _heights;
  Int32List? _biomes;
  int _w = 0, _h = 0;
  int _ox = 0, _oz = 0;      // scale 坐标原点

  bool _loading = false;
  String? _error;

  // 视角控制
  double _rotY = 0.6;        // 水平旋转（弧度）
  double _pitch = 0.55;      // 俯仰
  double _scale = 1.0;       // 缩放
  double _heightScale = 1.0; // 高度夸张系数

  @override
  void initState() {
    super.initState();
    _st.addListener(_onState);
    // ★ 不能直接在 initState 里读 context.size（布局还没完成）
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_st.ready) _reload();
    });
  }

  @override
  void dispose() {
    _st.removeListener(_onState);
    super.dispose();
  }

  void _onState() {
    if (!_st.ready) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _reload();
    });
  }

  Future<void> _reload() async {
    if (_loading || !_st.ready) return;
    // ★ 3D 用固定 48×48 网格，不依赖视图尺寸
    _loading = true;
    if (mounted) setState(() => _error = null);

    try {
      // ★ 3D 视角下采样点数少一些，保证流畅
      const grid = 48;   // 48×48 格
      final scaleUnits = _st.scale;  // 4
      _ox = (_st.viewCenterX / scaleUnits - grid / 2).round();
      _oz = (_st.viewCenterZ / scaleUnits - grid / 2).round();
      _w = grid;
      _h = grid;

      // ① 高度
      final hs = await NativeMc.genHeights(x: _ox, z: _oz, w: grid, h: grid);
      if (hs == null) {
        if (mounted) setState(() { _error = '高度生成失败'; _loading = false; });
        return;
      }

      // ② 群系（着色用）
      final bs = await NativeMc.genBiomes(
        x: _ox, z: _oz, w: grid, h: grid, scale: scaleUnits, y: 63,
      );
      if (bs != null) await _st.warmUp(bs.toSet());

      if (!mounted) return;
      setState(() {
        _heights = hs;
        _biomes = bs;
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { _error = '$e'; _loading = false; });
    }
  }

  void _onScale(ScaleUpdateDetails d) {
    setState(() {
      if (d.pointerCount >= 2) {
        _scale = (_scale * d.scale).clamp(0.3, 3.0);
      }
      // 单指拖动 = 旋转
      _rotY += d.focalPointDelta.dx * 0.008;
      _pitch = (_pitch + d.focalPointDelta.dy * 0.004).clamp(0.15, 1.3);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_st.ready) {
      return const Center(child: Text('先加载一个种子', style: TextStyle(color: Colors.white54)));
    }
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error!, style: const TextStyle(color: Colors.redAccent)),
            const SizedBox(height: 12),
            FilledButton(onPressed: _reload, child: const Text('重试')),
          ],
        ),
      );
    }

    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onScaleUpdate: _onScale,
            onDoubleTap: _reload,
            child: ClipRect(
              child: CustomPaint(
                painter: _Terrain3DPainter(
                  heights: _heights,
                  biomes: _biomes,
                  gridW: _w,
                  gridH: _h,
                  rotY: _rotY,
                  pitch: _pitch,
                  scale: _scale,
                  heightScale: _heightScale,
                  colorOf: _st.colorOfSync,
                ),
              ),
            ),
          ),
        ),
        if (_loading)
          const Positioned(
            top: 8, left: 0, right: 0,
            child: Center(child: CircularProgressIndicator()),
          ),
        // 高度夸张滑块
        Positioned(
          left: 12, right: 12, bottom: 8,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.height, size: 16, color: Colors.white70),
                Expanded(
                  child: Slider(
                    value: _heightScale,
                    min: 0.3,
                    max: 3.0,
                    onChanged: (v) => setState(() => _heightScale = v),
                  ),
                ),
                Text('${_heightScale.toStringAsFixed(1)}×',
                    style: const TextStyle(fontSize: 11, color: Colors.white70)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 等轴测地形绘制
class _Terrain3DPainter extends CustomPainter {
  final Float32List? heights;
  final Int32List? biomes;
  final int gridW, gridH;
  final double rotY, pitch, scale, heightScale;
  final int Function(int) colorOf;

  _Terrain3DPainter({
    this.heights,
    this.biomes,
    required this.gridW,
    required this.gridH,
    required this.rotY,
    required this.pitch,
    required this.scale,
    required this.heightScale,
    required this.colorOf,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF1a2330), Color(0xFF0a0c10)],
      ).createShader(Offset.zero & size),
    );

    final hs = heights;
    if (hs == null || gridW <= 0 || gridH <= 0) return;

    // ── 等轴测投影参数 ──
    final cosR = math.cos(rotY);
    final sinR = math.sin(rotY);
    final cosP = math.cos(pitch);
    final sinP = math.sin(pitch);

    // 每格在屏幕上的基准尺寸（按视图大小自适应）
    final cell = (math.min(size.width, size.height) / (gridW + gridH) * 2.6) * scale;

    // ★ 计算投影后的包围盒，用于精确居中
    double minSx = 1e9, maxSx = -1e9;
    double minSy = 1e9, maxSy = -1e9;
    {
      // 用四角估算（旋转后可能出现极值在边上，48 格够密，四角足够）
      for (final gx in [0.0, gridW.toDouble()]) {
        for (final gz in [0.0, gridH.toDouble()]) {
          final rx = gx * cosR - gz * sinR;
          final rz = gx * sinR + gz * cosR;
          final sx = (rx - rz) * cell * 0.5;
          final sy = (rx + rz) * cell * 0.5 * sinP;
          if (sx < minSx) minSx = sx;
          if (sx > maxSx) maxSx = sx;
          if (sy < minSy) minSy = sy;
          if (sy > maxSy) maxSy = sy;
        }
      }
    }
    // 屏幕中心对齐到投影包围盒中心
    final cx = size.width / 2 - (minSx + maxSx) / 2;
    final cy = size.height / 2 - (minSy + maxSy) / 2 + 20;

    // 找到高度范围做垂直居中
    double minH = 9999, maxH = -9999;
    for (final v in hs) {
      if (v < minH) minH = v;
      if (v > maxH) maxH = v;
    }
    final midH = (minH + maxH) / 2;

    // 投影函数：世界坐标 (gx, gy, gz) → 屏幕坐标
    // gy 是高度（方块），按 heightScale 放大
    Offset project(double gx, double gy, double gz) {
      // 先绕 Y 轴旋转
      final rx = gx * cosR - gz * sinR;
      final rz = gx * sinR + gz * cosR;

      // 等轴测：x 轴向右下，z 轴向左下
      final sx = (rx - rz) * cell * 0.5;
      // 垂直：rz 影响上下（深度），gy 影响上下（高度）
      final depth = (rx + rz) * cell * 0.5 * sinP;
      final height = (gy - midH) * cell * 0.18 * heightScale * cosP;

      return Offset(cx + sx, cy + depth - height);
    }

    // ── 收集所有格子，按深度排序（远的先画）──
    final cells = <_Cell>[];
    for (int j = 0; j < gridH; j++) {
      for (int i = 0; i < gridW; i++) {
        final idx = j * gridW + i;
        final h = hs[idx];
        if (h.isNaN || h <= 0) continue;

        // 深度：旋转后的 (x+z)，越大越远
        final gx = i.toDouble();
        final gz = j.toDouble();
        final rx = gx * cosR - gz * sinR;
        final rz = gx * sinR + gz * cosR;
        cells.add(_Cell(
          gx: gx, gy: h, gz: gz,
          depth: rx + rz,
          biomeId: biomes != null && idx < biomes!.length ? biomes![idx] : -1,
        ));
      }
    }
    cells.sort((a, b) => a.depth.compareTo(b.depth));

    // ── 逐格画柱体 ──
    for (final c in cells) {
      _drawCell(canvas, c, project, cell);
    }
  }

  void _drawCell(Canvas canvas, _Cell c, Offset Function(double, double, double) project, double cell) {
    // 4 个顶面顶点 + 4 个底面顶点
    const dx = 1.0;
    const dz = 1.0;
    // 底面高度取一个基准（比顶面低 40 格，形成「柱」的视觉）
    final baseY = c.gy - 6.0;

    // ★ 外扩 0.02 格消除相邻格子的抗锯齿缝隙
    const e = 0.02;
    final p00 = project(c.gx - e, c.gy, c.gz - e);
    final p10 = project(c.gx + dx + e, c.gy, c.gz - e);
    final p11 = project(c.gx + dx + e, c.gy, c.gz + dz + e);
    final p01 = project(c.gx - e, c.gy, c.gz + dz + e);

    final b01 = project(c.gx - e, baseY, c.gz + dz + e);
    final b11 = project(c.gx + dx + e, baseY, c.gz + dz + e);

    // 基础色
    final base = c.biomeId >= 0 ? Color(colorOf(c.biomeId)) : const Color(0xFF4A7A32);

    // 顶面（最亮）
    final top = Path()
      ..moveTo(p00.dx, p00.dy)
      ..lineTo(p10.dx, p10.dy)
      ..lineTo(p11.dx, p11.dy)
      ..lineTo(p01.dx, p01.dy)
      ..close();
    canvas.drawPath(
      top,
      Paint()..color = _shade(base, 1.0),
    );

    // ★ 只在前侧面朝观察者时画，减少远处毛刺
    // 判断依据：投影后 p01 在 p11 的左边（说明这个面朝我们）
    if (p01.dx < p11.dx || b01.dx < b11.dx) {
      final left = Path()
        ..moveTo(p01.dx, p01.dy)
        ..lineTo(p11.dx, p11.dy)
        ..lineTo(b11.dx, b11.dy)
        ..lineTo(b01.dx, b01.dy)
        ..close();
      canvas.drawPath(left, Paint()..color = _shade(base, 0.55));
    }


  }

  Color _shade(Color c, double f) {
    return Color.fromARGB(
      c.a.toInt() == 0 ? 255 : (c.a * 255).toInt(),
      ((c.r * 255) * f).clamp(0, 255).toInt(),
      ((c.g * 255) * f).clamp(0, 255).toInt(),
      ((c.b * 255) * f).clamp(0, 255).toInt(),
    );
  }

  @override
  bool shouldRepaint(_Terrain3DPainter old) =>
      old.heights != heights ||
      old.rotY != rotY ||
      old.pitch != pitch ||
      old.scale != scale ||
      old.heightScale != heightScale;
}

class _Cell {
  final double gx, gy, gz, depth;
  final int biomeId;
  const _Cell({
    required this.gx,
    required this.gy,
    required this.gz,
    required this.depth,
    required this.biomeId,
  });
}
