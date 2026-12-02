import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import '../../core/structures.dart';
import '../../state/app_state.dart';
import '../widgets/biome_map.dart';
import '../widgets/terrain_3d_view.dart';
import '../widgets/coord_bar.dart';
import '../widgets/biome_legend.dart';

class MapPage extends StatefulWidget {
  const MapPage({super.key});
  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final _st = AppState.I;
  final _seedCtrl = TextEditingController(text: '0');
  final _mapKey = GlobalKey<BiomeMapState>();
  final _t3dKey = GlobalKey<Terrain3DViewState>();
  bool _is3D = false;

  @override
  void initState() {
    super.initState();
    _st.addListener(_refresh);
    _boot();
  }

  @override
  void dispose() {
    _st.removeListener(_refresh);
    _seedCtrl.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  Future<void> _boot() async {
    await _st.loadVersions();
    // ★ 加载完版本后要立刻应用一次种子，否则 ready 一直是 false
    if (_st.mcId != 0 || _st.mcName.isNotEmpty) {
      await _st.applySeed(_st.seed);
    }
  }

  Future<void> _applySeed() async {
    final v = int.tryParse(_seedCtrl.text.trim());
    if (v == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('种子必须是整数')),
      );
      return;
    }
    final ok = await _st.applySeed(v);
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_st.error ?? '初始化失败')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('种子地图'),
        actions: [
          IconButton(
            tooltip: _is3D ? '切换 2D 地图' : '切换 3D 地形',
            icon: Icon(_is3D ? Icons.map_rounded : Icons.view_in_ar_rounded),
            onPressed: _st.ready
                ? () => setState(() => _is3D = !_is3D)
                : null,
          ),
          IconButton(
            tooltip: '保存截图',
            icon: const Icon(Icons.download_rounded),
            onPressed: _st.ready ? _saveScreenshot : null,
          ),
          IconButton(
            tooltip: '设置',
            icon: const Icon(Icons.tune_rounded),
            onPressed: _openSettings,
          ),
        ],
      ),
      body: SafeArea(
        top: false,   // AppBar 已处理顶部
        child: Column(
          children: [
            _seedBar(),
          Expanded(
            child: _st.ready
                ? (_is3D ? Terrain3DView(key: _t3dKey) : BiomeMap(key: _mapKey))
                : Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 16),
                        Text(
                          _st.error ?? '正在初始化…',
                          style: const TextStyle(color: Colors.white54),
                        ),
                      ],
                    ),
                  ),
            ),
            if (_st.ready) const BiomeLegend(),
            if (_st.ready) const CoordBar(),
          ],
        ),
      ),
      floatingActionButton: _st.ready
          ? FloatingActionButton(
              tooltip: '找结构',
              onPressed: _openStructureFinder,
              child: const Icon(Icons.search_rounded),
            )
          : null,
    );
  }

  Widget _seedBar() {
    return Container(
      // ★ 固定最小高度，避免被 Column 压扁
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Row(
        children: [
          const Icon(Icons.tag_rounded, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _seedCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: '世界种子',
                isDense: true,
                border: OutlineInputBorder(),
              ),
              onSubmitted: (_) => _applySeed(),
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            onPressed: _applySeed,
            child: const Text('加载'),
          ),
        ],
      ),
    );
  }


  Future<void> _saveScreenshot() async {
    final mapState = _mapKey.currentState;
    if (mapState == null) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      const SnackBar(content: Text('正在生成截图…'), duration: Duration(seconds: 1)),
    );

    final png = await mapState.capturePng();
    if (png == null) {
      messenger.showSnackBar(const SnackBar(content: Text('截图失败')));
      return;
    }

    try {
      final dir = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
      final ts = DateTime.now().toIso8601String().replaceAll(RegExp(r'[:.]'), '-').substring(0, 19);
      final f = File('${dir.path}/seed_${_st.seed}_$ts.png');
      await f.writeAsBytes(png);
      messenger.showSnackBar(
        SnackBar(
          content: Text('已保存到 ${f.path}'),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('保存失败: $e')));
    }
  }

  void _openSettings() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SettingsSheet(
        onVersionChanged: (id, name) => _st.setVersion(id, name),
        onDimChanged: (d) => _st.setDim(d),
      ),
    );
  }

  void _openStructureFinder() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _StructureFinderSheet(),
    );
  }
}

// ═══════════════════════════════════════════
//  设置面板
// ═══════════════════════════════════════════
class _SettingsSheet extends StatefulWidget {
  final void Function(int id, String name) onVersionChanged;
  final void Function(int dim) onDimChanged;

  const _SettingsSheet({
    required this.onVersionChanged,
    required this.onDimChanged,
  });

  @override
  State<_SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<_SettingsSheet> {
  late Future<List<Map<String, dynamic>>> _vers;

  @override
  void initState() {
    super.initState();
    _vers = _loadVersions();
  }

  Future<List<Map<String, dynamic>>> _loadVersions() async {
    // 复用 state（已有缓存）
    final st = AppState.I;
    return st.versionListSafe();
  }

  @override
  Widget build(BuildContext context) {
    final st = AppState.I;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      maxChildSize: 0.9,
      builder: (ctx, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.all(16),
        children: [
          const Text('设置', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),

          const Text('游戏版本', style: TextStyle(fontSize: 13, color: Colors.white60)),
          const SizedBox(height: 8),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _vers,
            builder: (c, snap) {
              if (!snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(12),
                  child: CircularProgressIndicator(),
                );
              }
              final vers = snap.data!;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: vers.map((v) {
                  final name = v['name'] as String;
                  final id = v['id'] as int;
                  final sel = st.mcName == name;
                  return ChoiceChip(
                    label: Text(name),
                    selected: sel,
                    onSelected: (_) {
                      widget.onVersionChanged(id, name);
                      setState(() {});
                    },
                  );
                }).toList(),
              );
            },
          ),

          const SizedBox(height: 24),
          const Text('维度', style: TextStyle(fontSize: 13, color: Colors.white60)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final d in [
                (0, '主世界'),
                (-1, '下界'),
                (1, '末地'),
              ])
                ChoiceChip(
                  label: Text(d.$2),
                  selected: st.dim == d.$1,
                  onSelected: (_) {
                    widget.onDimChanged(d.$1);
                    setState(() {});
                  },
                ),
            ],
          ),

          const SizedBox(height: 24),
          const Text('图层', style: TextStyle(fontSize: 13, color: Colors.white60)),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('显示结构标记'),
            value: st.showStructures,
            onChanged: (v) {
              st.setStructures(v);
              setState(() {});
            },
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('显示史莱姆区块'),
            subtitle: const Text('仅主世界', style: TextStyle(fontSize: 11)),
            value: st.showSlime,
            onChanged: (v) {
              st.setSlime(v);   // ★ 通知地图重载
              setState(() {});
            },
          ),

          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () {
              st.clearMarks();
              setState(() {});
            },
            icon: const Icon(Icons.clear_all, size: 18),
            label: const Text('清除所有结构标记'),
          ),

          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 8),
          const Text(
            '地形数据由 cubiomes 提供\nMIT License © 2020 Cubitect',
            style: TextStyle(fontSize: 11, color: Colors.white38, height: 1.6),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════
//  结构查找面板
// ═══════════════════════════════════════════
class _StructureFinderSheet extends StatefulWidget {
  const _StructureFinderSheet();
  @override
  State<_StructureFinderSheet> createState() => _StructureFinderSheetState();
}

class _StructureFinderSheetState extends State<_StructureFinderSheet> {
  McStructure? _pick;
  bool _searching = false;
  final _results = <String>[];

  Future<void> _search() async {
    final s = _pick;
    if (s == null) return;
    setState(() {
      _searching = true;
      _results.clear();
    });

    final sw = Stopwatch()..start();
    // ★ 一次 JNI 调用完成整个区域扫描（radius=10 → 21×21 region）
    final hits = await AppState.I.findStructuresNearby(s.id, radius: 10, maxCount: 48);
    sw.stop();

    if (hits.isEmpty) {
      _results.add('附近没找到 ${s.zhName}');
    } else {
      _results.add('找到 ${hits.length} 个 ${s.zhName}（耗时 ${sw.elapsedMilliseconds} ms）');
      _results.add('');
      for (final h in hits.take(20)) {
        _results.add('  ${h[0]}, ${h[1]}');
      }
      // 加到地图标记
      AppState.I.clearMarks();
      AppState.I.addMarks(hits.map((h) => StructureMark(
            type: s.id,
            zhName: s.zhName,
            x: h[0],
            z: h[1],
          )));
    }

    if (mounted) setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      builder: (ctx, scroll) => ListView(
        controller: scroll,
        padding: const EdgeInsets.all(16),
        children: [
          const Text('找结构', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          const Text('在当前种子的 ±10 region（±5120 格）范围内查找',
              style: TextStyle(fontSize: 11, color: Colors.white38)),
          const SizedBox(height: 16),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: McStructure.all.map((s) {
              return ChoiceChip(
                label: Text(s.zhName),
                selected: _pick?.id == s.id,
                onSelected: (_) => setState(() => _pick = s),
              );
            }).toList(),
          ),

          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: (_pick == null || _searching) ? null : _search,
            icon: _searching
                ? const SizedBox(
                    width: 16, height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.search),
            label: Text(_searching ? '搜索中…' : '开始查找'),
          ),

          if (_results.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Divider(),
            ..._results.map((r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: SelectableText(
                    r,
                    style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                )),
          ],
        ],
      ),
    );
  }
}
