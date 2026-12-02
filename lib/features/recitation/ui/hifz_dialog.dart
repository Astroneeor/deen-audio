import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../providers/hifz_controller.dart';

/// What the hifz dialog asks for: a range, how many plays, and the pause
/// between them.
typedef HifzRequest = ({int from, int to, int? times, Duration gap});

/// Asks for an ayah range to repeat. [ayahs] are the ayahs with timings.
Future<HifzRequest?> showHifzDialog(
  BuildContext context, {
  required List<int> ayahs,
  required int from,
}) => showDialog<HifzRequest>(
  context: context,
  builder: (_) => HifzDialog(ayahs: ayahs, from: from),
);

/// Pick-lists only (no typing): first and last ayah, plays, pause.
class HifzDialog extends StatefulWidget {
  const HifzDialog({super.key, required this.ayahs, required this.from});

  final List<int> ayahs;
  final int from;

  static const gaps = [0, 2, 5, 10];

  @override
  State<HifzDialog> createState() => _HifzDialogState();
}

class _HifzDialogState extends State<HifzDialog> {
  late int _from = widget.ayahs.contains(widget.from)
      ? widget.from
      : widget.ayahs.first;
  late int _to = _from;

  /// 0 stands for "until stopped".
  int _times = 3;
  int _gap = 0;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final ayahItems = [
      for (final a in widget.ayahs)
        DropdownMenuItem(value: a, child: Text('$a')),
    ];
    return AlertDialog(
      backgroundColor: sk.surface,
      shape: RoundedRectangleBorder(
        borderRadius: SakinaShape.radius,
        side: BorderSide(color: sk.rule),
      ),
      title: Text('Repeat a range', style: context.display(SakinaType.lg)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Row(
            label: 'From ayah',
            child: DropdownButton<int>(
              value: _from,
              items: ayahItems,
              onChanged: (v) => setState(() {
                _from = v!;
                if (_to < _from) _to = _from;
              }),
            ),
          ),
          _Row(
            label: 'To ayah',
            child: DropdownButton<int>(
              value: _to,
              items: [
                for (final i in ayahItems)
                  if (i.value! >= _from) i,
              ],
              onChanged: (v) => setState(() => _to = v!),
            ),
          ),
          _Row(
            label: 'Plays',
            child: DropdownButton<int>(
              value: _times,
              items: [
                for (final n in HifzController.repeatCounts)
                  DropdownMenuItem(value: n, child: Text('×$n')),
                const DropdownMenuItem(value: 0, child: Text('Until stopped')),
              ],
              onChanged: (v) => setState(() => _times = v!),
            ),
          ),
          _Row(
            label: 'Pause between',
            child: DropdownButton<int>(
              value: _gap,
              items: [
                for (final s in HifzDialog.gaps)
                  DropdownMenuItem(
                    value: s,
                    child: Text(s == 0 ? 'None' : '$s seconds'),
                  ),
              ],
              onChanged: (v) => setState(() => _gap = v!),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel', style: TextStyle(color: sk.textMuted)),
        ),
        TextButton(
          autofocus: true,
          onPressed: () => Navigator.of(context).pop<HifzRequest>((
            from: _from,
            to: _to,
            times: _times == 0 ? null : _times,
            gap: Duration(seconds: _gap),
          )),
          child: Text('Start', style: TextStyle(color: sk.accentText)),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      SizedBox(
        width: 120,
        child: Text(label, style: TextStyle(color: context.sk.textMuted)),
      ),
      child,
    ],
  );
}
