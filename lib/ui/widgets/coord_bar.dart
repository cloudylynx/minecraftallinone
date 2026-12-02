import 'package:flutter/material.dart';
import '../../state/app_state.dart';

/// 底部坐标条：显示当前视野中心的方块坐标，点击可跳转
class CoordBar extends StatelessWidget {
  const CoordBar({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppState.I;
    final cs = Theme.of(context).colorScheme;

    return Material(
      color: cs.surfaceContainerHighest.withValues(alpha: 0.92),
      child: InkWell(
        onTap: () => _showJumpDialog(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(Icons.my_location_rounded, size: 16, color: cs.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'X ${st.viewCenterX.round()}   Z ${st.viewCenterZ.round()}',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${st.viewZoom.toStringAsFixed(1)}×',
                style: TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 12,
                  color: cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 10),
              Icon(Icons.open_in_new_rounded, size: 15, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  void _showJumpDialog(BuildContext context) {
    final st = AppState.I;
    showDialog(
      context: context,
      builder: (_) => _JumpDialog(initialX: st.viewCenterX, initialZ: st.viewCenterZ),
    );
  }
}

class _JumpDialog extends StatefulWidget {
  final double initialX;
  final double initialZ;
  const _JumpDialog({required this.initialX, required this.initialZ});

  @override
  State<_JumpDialog> createState() => _JumpDialogState();
}

class _JumpDialogState extends State<_JumpDialog> {
  late final _x = TextEditingController(text: widget.initialX.round().toString());
  late final _z = TextEditingController(text: widget.initialZ.round().toString());

  @override
  void dispose() {
    _x.dispose();
    _z.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('跳转到坐标'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _x,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            decoration: const InputDecoration(
              labelText: 'X（方块）',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _z,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            decoration: const InputDecoration(
              labelText: 'Z（方块）',
              isDense: true,
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            _x.text = '0';
            _z.text = '0';
          },
          child: const Text('归零'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: () {
            final x = double.tryParse(_x.text.trim());
            final z = double.tryParse(_z.text.trim());
            if (x == null || z == null) return;
            AppState.I.jumpTo(x, z);
            Navigator.pop(context);
          },
          child: const Text('跳转'),
        ),
      ],
    );
  }
}
