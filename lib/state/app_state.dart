import 'package:flutter/foundation.dart';
import '../core/native_mc.dart';
import '../core/biome_names_zh.dart';

/// 全局状态（简单实现，不引状态管理库）
class AppState extends ChangeNotifier {
  static final AppState I = AppState._();
  AppState._();

  // ── 用户设置 ──
  int mcId = 0;
  String mcName = '1.21';
  int seed = 0;
  int dim = NativeMc.dimOverworld;
  int scale = 4;

  // ── 状态 ──
  bool ready = false;
  String? error;

  // ── 群系颜色缓存（避免每次都过 JNI）──
  final Map<int, int> _colorCache = {};
  final Map<int, String> _nameCache = {};

  /// 初始化版本列表
  Future<void> loadVersions() async {
    final vers = await NativeMc.versionList();
    if (vers.isEmpty) {
      error = '版本列表为空（native 库未加载？）';
      notifyListeners();
      return;
    }
    // 默认选 1.21
    final idx = vers.indexWhere((v) => v['name'] == '1.21');
    final pick = idx >= 0 ? vers[idx] : vers[vers.length - 1];
    mcId = pick['id'] as int;
    mcName = pick['name'] as String;
    notifyListeners();
  }

  /// 应用种子
  Future<bool> applySeed(int newSeed) async {
    error = null;
    final ok = await NativeMc.init(mc: mcId, seed: newSeed, dim: dim);
    if (ok) {
      seed = newSeed;
      ready = true;
    } else {
      error = '初始化失败（版本 $mcName）';
      ready = false;
    }
    notifyListeners();
    return ok;
  }

  /// 切换版本
  Future<void> setVersion(int id, String name) async {
    mcId = id;
    mcName = name;
    _colorCache.clear();
    _nameCache.clear();
    if (ready) await applySeed(seed);
    notifyListeners();
  }

  /// 切换维度
  Future<void> setDim(int d) async {
    dim = d;
    if (ready) await applySeed(seed);
    notifyListeners();
  }

  /// 取群系颜色（带缓存）
  Future<int> colorOf(int biomeId) async {
    final c = _colorCache[biomeId];
    if (c != null) return c;
    final v = await NativeMc.biomeColor(biomeId);
    _colorCache[biomeId] = v;
    return v;
  }

  /// 取群系名（带缓存）
  Future<String> nameOf(int biomeId) async {
    final n = _nameCache[biomeId];
    if (n != null) return n;
    final v = await NativeMc.biomeName(biomeId);
    final zh = biomeZh(v);
    _nameCache[biomeId] = zh;
    return zh;
  }


  // ── 版本列表缓存 ──
  List<Map<String, dynamic>>? _versions;

  Future<List<Map<String, dynamic>>> versionListSafe() async {
    _versions ??= await NativeMc.versionList();
    return _versions!;
  }

  /// 找结构
  ///
  /// 返回 [x, z] 或 null（未找到）
  Future<List<int>?> findStructure(int type, int rx, int rz) async {
    final r = await NativeMc.getStructurePos(type: type, rx: rx, rz: rz);
    if (r.length < 3 || r[2] != 1) return null;
    return [r[0], r[1]];
  }


  /// 批量找结构（快）
  Future<List<List<int>>> findStructuresNearby(
    int type, {
    int centerRx = 0,
    int centerRz = 0,
    int radius = 10,
    int maxCount = 64,
  }) =>
      NativeMc.findStructuresNearby(
        type: type,
        centerRx: centerRx,
        centerRz: centerRz,
        radius: radius,
        maxCount: maxCount,
      );


  // ── 地图上的结构标记 ──
  final List<StructureMark> structureMarks = [];
  bool showStructures = true;
  bool showSlime = false;

  void addMarks(Iterable<StructureMark> m) {
    structureMarks.addAll(m);
    notifyListeners();
  }

  void clearMarks() {
    structureMarks.clear();
    notifyListeners();
  }


  /// 切换史莱姆图层（对外公开方法，避免直接调 notifyListeners）
  void setSlime(bool v) {
    showSlime = v;
    notifyListeners();
  }

  void setStructures(bool v) {
    showStructures = v;
    notifyListeners();
  }


  // ── 视野（供坐标显示 / 跳转）──
  /// 视野中心的方块坐标
  double viewCenterX = 0;
  double viewCenterZ = 0;

  /// 每格的像素数
  double viewZoom = 4;

  /// 跳转到指定方块坐标
  void jumpTo(double blockX, double blockZ, {double? zoom}) {
    viewCenterX = blockX;
    viewCenterZ = blockZ;
    if (zoom != null) viewZoom = zoom.clamp(1.0, 32.0);
    notifyListeners();
  }

  /// 群系图例：当前地图上出现过的群系
  final Map<int, int> legendCounts = {};

  void updateLegend(Iterable<int> ids) {
    legendCounts.clear();
    for (final id in ids) {
      if (id < 0) continue;
      legendCounts[id] = (legendCounts[id] ?? 0) + 1;
    }
    // ★ 触发通知，否则图例不刷新
    notifyListeners();
  }

  int colorOfSync(int biomeId) => _colorCache[biomeId] ?? 0xFF888888;
  String nameOfSync(int biomeId) => _nameCache[biomeId] ?? '...';

  /// 预热一批群系的颜色/名称
  Future<void> warmUp(Iterable<int> ids) async {
    for (final id in ids.toSet()) {
      if (!_colorCache.containsKey(id)) {
        _colorCache[id] = await NativeMc.biomeColor(id);
      }
      if (!_nameCache.containsKey(id)) {
        _nameCache[id] = biomeZh(await NativeMc.biomeName(id));
      }
    }
    notifyListeners();
  }
}

/// 地图上的一个结构标记
class StructureMark {
  final int type;
  final String zhName;
  final int x; // 方块坐标
  final int z;

  const StructureMark({
    required this.type,
    required this.zhName,
    required this.x,
    required this.z,
  });
}
