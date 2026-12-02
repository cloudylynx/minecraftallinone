import 'package:flutter/material.dart';
import '../../state/app_state.dart';

/// 群系图例：可折叠，默认收起成一条
class BiomeLegend extends StatefulWidget {
  const BiomeLegend({super.key});

  @override
  State<BiomeLegend> createState() => _BiomeLegendState();
}

class _BiomeLegendState extends State<BiomeLegend> {
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    // ★ 监听状态变化（图例数据更新时重绘）
    AppState.I.addListener(_onChange);
  }

  @override
  void dispose() {
    AppState.I.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final st = AppState.I;
    final cs = Theme.of(context).colorScheme;

    if (st.legendCounts.isEmpty) return const SizedBox.shrink();

    final entries = st.legendCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    // ★ 收起状态：只显示前 5 个 + 展开按钮（一行）
    if (!_expanded) {
      return Material(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.92),
        child: InkWell(
          onTap: () => setState(() => _expanded = true),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: entries.take(5).map((e) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 12),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 9, height: 9,
                                decoration: BoxDecoration(
                                  color: Color(st.colorOfSync(e.key)),
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(st.nameOfSync(e.key),
                                  style: const TextStyle(fontSize: 10.5)),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
                Text('${entries.length} 种',
                    style: TextStyle(fontSize: 10.5, color: cs.onSurfaceVariant)),
                const SizedBox(width: 4),
                Icon(Icons.keyboard_arrow_up_rounded,
                    size: 16, color: cs.onSurfaceVariant),
              ],
            ),
          ),
        ),
      );
    }

    // 展开状态：完整列表
    return Container(
      constraints: const BoxConstraints(maxHeight: 240),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.96),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = false),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 12, 6),
              child: Row(
                children: [
                  Icon(Icons.palette_outlined, size: 15, color: cs.primary),
                  const SizedBox(width: 8),
                  Text('群系图例（${entries.length}）',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Icon(Icons.keyboard_arrow_down_rounded,
                      size: 18, color: cs.onSurfaceVariant),
                ],
              ),
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: entries.take(60).map((e) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: cs.surface,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: cs.outlineVariant.withValues(alpha: 0.4),
                        width: 0.6,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 10, height: 10,
                          decoration: BoxDecoration(
                            color: Color(st.colorOfSync(e.key)),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(st.nameOfSync(e.key),
                            style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
