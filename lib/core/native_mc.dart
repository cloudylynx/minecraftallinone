import 'dart:typed_data';
import 'package:flutter/services.dart';

/// cubiomes 的 Dart 侧桥
///
/// 地形/群系/结构算法来自 cubiomes（MIT License, Copyright (c) 2020 Cubitect）
/// https://github.com/Cubitect/cubiomes
class NativeMc {
  static const _ch = MethodChannel('com.cloudylynx.minecraftallinone/native');

  // ── 维度 ──
  static const int dimNether = -1;
  static const int dimOverworld = 0;
  static const int dimEnd = 1;

  /// 初始化生成器
  static Future<bool> init({
    required int mc,
    required int seed,
    int dim = dimOverworld,
  }) async =>
      await _ch.invokeMethod<bool>('init', {
        'mc': mc,
        'seed': seed,
        'dim': dim,
      }) ??
      false;

  /// 查单点群系 ID
  static Future<int> getBiomeAt({
    required int x,
    required int z,
    int scale = 4,
    int y = 63,
  }) async =>
      await _ch.invokeMethod<int>('getBiomeAt', {
        'x': x,
        'z': z,
        'scale': scale,
        'y': y,
      }) ??
      -1;



  /// 生成地表高度（方块单位），用于 3D 地形
  ///
  /// 返回 w*h 的 Float32List，索引 `z * w + x`
  static Future<Float32List?> genHeights({
    required int x,
    required int z,
    required int w,
    required int h,
  }) async {
    final r = await _ch.invokeMethod<List<double>>('genHeights', {
      'x': x,
      'z': z,
      'w': w,
      'h': h,
    });
    if (r == null) return null;
    return Float32List.fromList(r);
  }

  /// 批量找结构（一次 JNI 调用完成整个区域扫描）
  ///
  /// 返回 [[x1,z1], [x2,z2], ...]，按距离中心由近到远
  static Future<List<List<int>>> findStructuresNearby({
    required int type,
    required int centerRx,
    required int centerRz,
    int radius = 10,
    int maxCount = 64,
  }) async {
    final r = await _ch.invokeMethod<List<int>>('findStructuresNearby', {
      'type': type,
      'centerRx': centerRx,
      'centerRz': centerRz,
      'radius': radius,
      'maxCount': maxCount,
    });
    if (r == null) return const [];
    final out = <List<int>>[];
    for (var i = 0; i + 1 < r.length; i += 2) {
      if (r[i] == 0 && r[i + 1] == 0) continue;
      out.add([r[i], r[i + 1]]);
    }
    return out;
  }

  /// 批量生成群系（主渲染路径）
  ///
  /// 返回 width*height 的群系 ID 数组，索引是 `y * width + x`
  static Future<Int32List?> genBiomes({
    required int x,
    required int z,
    required int w,
    required int h,
    int scale = 4,
    int y = 63,
  }) async {
    final r = await _ch.invokeMethod<List<int>>('genBiomes', {
      'x': x,
      'z': z,
      'w': w,
      'h': h,
      'scale': scale,
      'y': y,
    });
    if (r == null) return null;
    return Int32List.fromList(r);
  }

  /// 群系英文名
  static Future<String> biomeName(int id) async =>
      await _ch.invokeMethod<String>('biomeName', {'id': id}) ?? 'unknown';

  /// 群系颜色（ARGB）
  static Future<int> biomeColor(int id) async =>
      await _ch.invokeMethod<int>('biomeColor', {'id': id}) ?? 0xFF888888;

  /// 找结构坐标
  ///
  /// 返回 [x, z, valid]，valid==1 表示找到
  static Future<List<int>> getStructurePos({
    required int type,
    required int rx,
    required int rz,
  }) async {
    final r = await _ch.invokeMethod<List<int>>('getStructurePos', {
      'type': type,
      'rx': rx,
      'rz': rz,
    });
    return r ?? const [0, 0, 0];
  }

  /// 结构是否能在此处生成（检查群系条件）
  static Future<bool> isViableStructure({
    required int type,
    required int bx,
    required int bz,
  }) async =>
      await _ch.invokeMethod<bool>('isViableStructure', {
        'type': type,
        'bx': bx,
        'bz': bz,
      }) ??
      false;

  /// 是否史莱姆区块
  static Future<bool> isSlimeChunk({required int cx, required int cz}) async =>
      await _ch.invokeMethod<bool>('isSlimeChunk', {'cx': cx, 'cz': cz}) ??
      false;

  /// 批量算史莱姆区块（1=是，0=否）
  static Future<Uint8List?> genSlimeChunks({
    required int cx0,
    required int cz0,
    required int w,
    required int h,
  }) async {
    final r = await _ch.invokeMethod<List<int>>('genSlimeChunks', {
      'cx0': cx0,
      'cz0': cz0,
      'w': w,
      'h': h,
    });
    if (r == null) return null;
    return Uint8List.fromList(r);
  }

  /// 版本列表 [{'name': '1.21', 'id': 30}, ...]
  static Future<List<Map<String, dynamic>>> versionList() async {
    final r = await _ch.invokeMethod<List<dynamic>>('versionList');
    return (r ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }
}
