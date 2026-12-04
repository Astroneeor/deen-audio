import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../shared/layout/compact_layout.dart';
import '../providers/settings_providers.dart';

/// Latitude and longitude typed by hand, for places the city list does not
/// have. Shown under "Enter coordinates manually" in the location tile.
class ManualCoordinates extends ConsumerStatefulWidget {
  const ManualCoordinates({super.key});

  @override
  ConsumerState<ManualCoordinates> createState() => _ManualCoordinatesState();
}

class _ManualCoordinatesState extends ConsumerState<ManualCoordinates> {
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();
  String? _error;

  @override
  void initState() {
    super.initState();
    _showSaved(ref.read(locationSettingsProvider));
  }

  @override
  void dispose() {
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  /// Puts the saved coordinates into the fields, leaving a field alone when
  /// it already holds that value (so saving never reformats what was typed).
  void _showSaved(LocationSettings loc) {
    void sync(TextEditingController ctrl, double? saved) {
      if (saved != null && double.tryParse(ctrl.text.trim()) != saved) {
        ctrl.text = saved.toString();
      }
    }

    sync(_latCtrl, loc.latitude);
    sync(_lngCtrl, loc.longitude);
  }

  void _save() {
    final coords = LocationSettings.parseCoordinates(
      _latCtrl.text,
      _lngCtrl.text,
    );
    setState(() {
      _error = coords == null
          ? 'Enter valid coordinates (lat -90 to 90, lng -180 to 180)'
          : null;
    });
    if (coords == null) return;
    ref
        .read(locationSettingsProvider.notifier)
        .setLocation(coords.latitude, coords.longitude);
  }

  @override
  Widget build(BuildContext context) {
    // The saved location is read from disk asynchronously, and a city can
    // be picked above while these fields are open.
    ref.listen(locationSettingsProvider, (previous, next) {
      if (previous?.latitude != next.latitude ||
          previous?.longitude != next.longitude) {
        _showSaved(next);
      }
    });
    final sk = context.sk;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _field('Latitude', _latCtrl, '21.3891')),
            const SizedBox(width: 10),
            Expanded(child: _field('Longitude', _lngCtrl, '39.8579')),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: sk.accentFill,
                  foregroundColor: sk.onAccent,
                  textStyle: const TextStyle(
                    fontFamily: SakinaType.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          _error ?? 'In degrees. South and west are negative.',
          style: TextStyle(
            color: _error == null ? sk.textMuted : sk.alertText,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _field(String label, TextEditingController ctrl, String hint) {
    final sk = context.sk;
    return TextField(
      controller: ctrl,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      style: TextStyle(color: sk.text, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: sk.textMuted, fontSize: 12),
        hintText: hint,
        hintStyle: TextStyle(color: sk.textMuted, fontSize: 12),
        isDense: true,
        // Finger-sized on a phone.
        contentPadding: EdgeInsets.symmetric(
          horizontal: 8,
          vertical: context.isCompact ? 14 : 8,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: SakinaShape.radius,
          borderSide: BorderSide(color: sk.rule),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: SakinaShape.radius,
          borderSide: BorderSide(color: sk.brassText),
        ),
      ),
    );
  }
}
