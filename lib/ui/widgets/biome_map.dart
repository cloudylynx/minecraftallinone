import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../core/native_mc.dart';
import '../../core/structures.dart';
import '../../state/app_state.dart';

/// 群系地图
///
/// 渲染原理：
///   ① 当前视口 = center(chunk) + 缩放级别
///   ② 按屏幕像素反算需要多少格群系
///   ③ 一次 JNI 调用拿回全部群系 ID（genBiomes）
///   ④ 用 Canvas.drawRawAtlas / 逐格填色画出来
///
/// 性能：一次 64×64 的 genBiomes 约需 3~15ms（含 JNI 往返），
///       拖动时按 1/4 分辨率采样保持流畅。
class BiomeMap extends StatefulWidget {
  const BiomeMap({super.key});

  @override
  State<BiomeMap> createState() => BiomeMapState();
}

class BiomeMapState extends State<BiomeMap> {
  final _st = AppState.I;

  // 视口中心（scale 单位，默认 chunk×4）
  double _cx = 0;
  double _cz = 0;
  // 每格在屏幕上的像素（缩放）
  double _zoom = 4;

  Int32List? _buf;
  // 外部跳转标记（触发一次重定位）
  double? _lastJumpX, _lastJumpZ;
  Uint8List? _slime;   // 史莱姆区块（chunk 粒度）
  int _slimeW = 0, _slimeH = 0;
  int _slimeOX = 0, _slimeOZ = 0;
  int _bufOX = 0, _bufOZ = 0;
  bool _loading = false;

  // 单格 -> 图片（避免逐格 drawRect 的开销）
  ui.Image? _cachedImage;

  @override
  void initState() {
    super.initState();
    _st.addListener(_onStateChange);
  }

  @override
  void dispose() {
    _st.removeListener(_onStateChange);
    super.dispose();
  }

  void _onStateChange() {
    if (!_st.ready) return;
    // ★ 外部跳转：视野中心变了就重定位
    if (_st.viewCenterX != _lastJumpX || _st.viewCenterZ != _lastJumpZ) {
      _lastJumpX = _st.viewCenterX;
      _lastJumpZ = _st.viewCenterZ;
      _cx = _st.viewCenterX / _st.scale;
      _cz = _st.viewCenterZ / _st.scale;
      _zoom = _st.viewZoom;
      setState(() {});
    }
    _reload();
  }

  Future<void> _reload() async {
    if (!_st.ready || _loading) return;
    final size = context.size;
    if (size == null || size.isEmpty) return;

    _loading = true;
    try {
      // 需要多少格
      final cols = (size.width / _zoom).ceil() + 2;
      final rows = (size.height / _zoom).ceil() + 2;
      if (cols <= 0 || rows <= 0 || cols > 512 || rows > 512) return;

      // 视口左上角（scale 单位）
      final ox = (_cx - cols / 2).floor();
      final oz = (_cz - rows / 2).floor();

      final data = await NativeMc.genBiomes(
        x: ox, z: oz, w: cols, h: rows,
        scale: _st.scale, y: 63,
      );
      if (data == null || !mounted) return;

      // 预热颜色
      await _st.warmUp(data.toSet());

      // ★ 更新图例
      _st.updateLegend(data);

      // 生成图片
      final img = await _makeImage(data, cols, rows);

      // ★ 顺便算史莱姆区块（chunk 粒度）
      Uint8List? slime;
      int sw = 0, sh = 0, sox = 0, soz = 0;
      if (_st.showSlime && _st.dim == NativeMc.dimOverworld) {

        sox = (ox / 4).floor();
        soz = (oz / 4).floor();
        sw = (cols / 4).ceil() + 2;
        sh = (rows / 4).ceil() + 2;
        if (sw > 0 && sh > 0 && sw <= 1024 && sh <= 1024) {
          slime = await NativeMc.genSlimeChunks(
              cx0: sox, cz0: soz, w: sw, h: sh);
        }
      }
      if (!mounted) return;

      setState(() {
        _buf = data;


        _bufOX = ox;
        _bufOZ = oz;
        _cachedImage?.dispose();
        _cachedImage = img;
        _slime = slime;
        _slimeW = sw;
        _slimeH = sh;
        _slimeOX = sox;
        _slimeOZ = soz;
      });
    } finally {
      _loading = false;
    }
  }

  /// 把群系 ID 数组转成一张图片
  Future<ui.Image> _makeImage(Int32List ids, int w, int h) async {
    final rgba = Uint8List(w * h * 4);
    for (int i = 0; i < ids.length; i++) {
      final c = _st.colorOfSync(ids[i]);
      rgba[i * 4 + 0] = (c >> 16) & 0xFF; // R
      rgba[i * 4 + 1] = (c >> 8) & 0xFF;  // G
      rgba[i * 4 + 2] = c & 0xFF;         // B
      rgba[i * 4 + 3] = 0xFF;             // A
    }
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      rgba, w, h, ui.PixelFormat.rgba8888, completer.complete,
    );
    return completer.future;
  }


  /// 把当前视图导出成 PNG（不含 UI，只要地图）
  ///
  /// 用于保存/分享
  Future<Uint8List?> capturePng() async {
    final img = _cachedImage;
    if (img == null) return null;

    // 新建一张同尺寸的图，画上群系 + 结构标记
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    final size = context.size;
    if (size == null) return null;

    _MapPainter(
      image: img,
      bufOX: _bufOX,
      bufOZ: _bufOZ,
      zoom: _zoom,
      cx: _cx,
      cz: _cz,
      marks: _st.structureMarks,
      scale: _st.scale,
      showStructures: _st.showStructures,
      slime: _slime,
      slimeW: _slimeW,
      slimeH: _slimeH,
      slimeOX: _slimeOX,
      slimeOZ: _slimeOZ,
    ).paint(canvas, size);

    final picture = recorder.endRecording();
    final out = await picture.toImage(size.width.round(), size.height.round());
    final data = await out.toByteData(format: ui.ImageByteFormat.png);
    out.dispose();
    picture.dispose();
    return data?.buffer.asUint8List();
  }

  void _onScale(ScaleUpdateDetails d) {
    final oldZoom = _zoom;

    setState(() {
      // ① 缩放
      if (d.pointerCount >= 2) {
        _zoom = (_zoom * d.scale).clamp(1.0, 32.0);
      }
      // ② 拖动（单指或双指都会带 focalPointDelta）
      _cx -= d.focalPointDelta.dx / _zoom;
      _cz -= d.focalPointDelta.dy / _zoom;
    });

    // ★ 同步视野到全局状态（坐标显示用）
    _st.viewCenterX = _cx * _st.scale;
    _st.viewCenterZ = _cz * _st.scale;
    _st.viewZoom = _zoom;

    // 缩放幅度大才重算瓦片，拖动时用现有瓦片平移
    if ((_zoom - oldZoom).abs() > 0.5) {
      _reload();
    } else if (d.pointerCount >= 2) {
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      // ★ Flutter 要求：scale 是 pan 的超集，不能同时给 onPanUpdate 和 onScaleUpdate
      onScaleUpdate: _onScale,
      child: LayoutBuilder(
        builder: (ctx, cons) {
          // 首帧后触发加载
          if (_buf == null && _st.ready) {
            WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
          }
          // ★ ClipRect: CustomPaint 默认不裁剪，会画到父容器外
          return ClipRect(
            child: CustomPaint(
            size: Size(cons.maxWidth, cons.maxHeight),
            painter: _MapPainter(
              image: _cachedImage,
              bufOX: _bufOX,
              bufOZ: _bufOZ,
              zoom: _zoom,
              cx: _cx,
              cz: _cz,
              marks: _st.structureMarks,
              scale: _st.scale,
              showStructures: _st.showStructures,
              slime: _slime,
              slimeW: _slimeW,
              slimeH: _slimeH,
              slimeOX: _slimeOX,
              slimeOZ: _slimeOZ,
            ),
          ),
          );
        },
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  final ui.Image? image;
  final int bufOX, bufOZ;
  final double zoom, cx, cz;
  final List<StructureMark> marks;
  final int scale;
  final bool showStructures;
  final Uint8List? slime;
  final int slimeW, slimeH, slimeOX, slimeOZ;

  _MapPainter({
    this.image,
    required this.bufOX,
    required this.bufOZ,
    required this.zoom,
    required this.cx,
    required this.cz,
    this.marks = const [],
    this.scale = 4,
    this.showStructures = true,
    this.slime,
    this.slimeW = 0,
    this.slimeH = 0,
    this.slimeOX = 0,
    this.slimeOZ = 0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF101418),
    );

    final img = image;
    if (img == null) {
      final tp = TextPainter(
        text: const TextSpan(
          text: '正在生成地图…',
          style: TextStyle(color: Colors.white38, fontSize: 13),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(
        (size.width - tp.width) / 2,
        (size.height - tp.height) / 2,
      ));
      return;
    }

    // 视口左上角在 scale 坐标里的位置
    final viewLeft = cx - size.width / 2 / zoom;
    final viewTop = cz - size.height / 2 / zoom;

    // 图片左上角相对视口的偏移（像素）
    final dx = (bufOX - viewLeft) * zoom;
    final dy = (bufOZ - viewTop) * zoom;

    final dst = Rect.fromLTWH(
      dx, dy,
      img.width * zoom,
      img.height * zoom,
    );

    // 用 filterQuality=none 保持像素风
    canvas.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      dst,
      Paint()..filterQuality = FilterQuality.none,
    );

    // ── 画史莱姆区块（半透明绿）──
    if (slime != null && slimeW > 0 && slimeH > 0) {
      // 一个 chunk 在 scale 坐标里占 1 单位（scale=4 时），
      // 换算到屏幕像素：
      // ★ 1 chunk = 16 格。scale=4 时 1 scale 单位 = 4 格，所以 1 chunk = 4 scale 单位
      final chunkPx = zoom * 4;

      final sp = Paint()
        ..color = const Color(0x5522DD44)
        ..style = PaintingStyle.fill;

      for (int j = 0; j < slimeH; j++) {
        for (int i = 0; i < slimeW; i++) {
          if (slime![j * slimeW + i] == 0) continue;

          final wx = (slimeOX + i) * 4.0;   // chunk → scale
          final wz = (slimeOZ + j) * 4.0;

          final px = (wx - viewLeft) * chunkPx;
          final py = (wz - viewTop) * chunkPx;

          if (px + chunkPx < 0 || px > size.width) continue;
          if (py + chunkPx < 0 || py > size.height) continue;

          canvas.drawRect(
            Rect.fromLTWH(px, py, chunkPx, chunkPx),
            sp,
          );
        }
      }
    }

    // ── 画结构标记 ──
    if (marks.isNotEmpty && showStructures) {
      final paint = Paint()..color = const Color(0xFFFF5252);
      final ring = Paint()
        ..color = const Color(0xFFFFD740)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
      final tpStyle = const TextStyle(
        color: Colors.white,
        fontSize: 9,
        fontWeight: FontWeight.bold,
        shadows: [Shadow(color: Colors.black, blurRadius: 2)],
      );

      for (final m in marks) {
        // 方块坐标 → scale 坐标
        final sx = m.x / scale;
        final sz = m.z / scale;

        // scale 坐标 → 屏幕像素
        final px = (sx - viewLeft) * zoom;
        final py = (sz - viewTop) * zoom;

        // 视口外跳过
        if (px < -40 || px > size.width + 40) continue;
        if (py < -40 || py > size.height + 40) continue;

        // ★ 用结构专属图标（Material Icons），退化时画圆点
        final icon = McStructure.byId(m.type)?.icon;
        if (icon != null) {
          final tp = TextPainter(
            text: TextSpan(
              text: String.fromCharCode(icon.codePoint),
              style: TextStyle(
                fontSize: 18,
                fontFamily: icon.fontFamily,
                package: icon.fontPackage,
                color: const Color(0xFFFFD740),
                shadows: const [Shadow(color: Colors.black, blurRadius: 3)],
              ),
            ),
            textDirection: TextDirection.ltr,
          )..layout();
          tp.paint(canvas, Offset(px - tp.width / 2, py - tp.height / 2));
        } else {
          canvas.drawCircle(Offset(px, py), 5, paint);
          canvas.drawCircle(Offset(px, py), 8, ring);
        }

        // 标签
        final label = TextPainter(
          text: TextSpan(text: m.zhName, style: tpStyle),
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: 90);
        label.paint(canvas, Offset(px + 11, py - 6));
      }
    }
  }

  @override
  bool shouldRepaint(_MapPainter old) =>
      old.image != image ||
      old.zoom != zoom ||
      old.bufOX != bufOX ||
      old.bufOZ != bufOZ ||
      old.marks.length != marks.length ||
      old.slime != slime;
}
