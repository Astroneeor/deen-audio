import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../prayer/data/prayer_format.dart';
import '../../prayer/ui/city_picker.dart';
import '../providers/settings_providers.dart';
import 'manual_coordinates.dart';

/// Settings tile: where prayer times are calculated for (a city from the
/// offline list, or coordinates typed by hand) and the calculation method.
class LocationTile extends ConsumerStatefulWidget {
  const LocationTile({super.key});

  @override
  ConsumerState<LocationTile> createState() => _LocationTileState();
}

class _LocationTileState extends ConsumerState<LocationTile> {
  /// Null until the user opens or closes the coordinate fields; until then
  /// they are open only for a location that was typed in.
  bool? _manual;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    final loc = ref.watch(locationSettingsProvider);
    final manual = _manual ?? (loc.hasLocation && loc.placeName == null);
    final muted = TextStyle(color: sk.textMuted, fontSize: SakinaType.xs);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.location_on_outlined, color: sk.textMuted, size: 18),
              const SizedBox(width: 12),
              Text(
                'Prayer location',
                style: TextStyle(color: sk.text, fontSize: 14),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  loc.placeLabel ?? 'Not set',
                  key: const ValueKey('prayer-place'),
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: loc.hasLocation ? sk.text : sk.textMuted,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const CityPicker(),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => setState(() => _manual = !manual),
              style: TextButton.styleFrom(
                foregroundColor: sk.textMuted,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                textStyle: const TextStyle(
                  fontFamily: SakinaType.text,
                  fontSize: SakinaType.xs,
                ),
              ),
              icon: Icon(
                manual ? Icons.expand_less : Icons.expand_more,
                size: 16,
              ),
              label: const Text('Enter coordinates manually'),
            ),
          ),
          if (manual) ...[const SizedBox(height: 6), const ManualCoordinates()],
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Method:',
                style: TextStyle(color: sk.textMuted, fontSize: 13),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: DropdownButton<String>(
                  value: loc.calculationMethod,
                  isExpanded: true,
                  dropdownColor: sk.surface,
                  style: TextStyle(
                    fontFamily: SakinaType.text,
                    color: sk.text,
                    fontSize: 13,
                  ),
                  underline: const SizedBox(),
                  onChanged: (v) {
                    if (v != null) {
                      ref.read(locationSettingsProvider.notifier).setMethod(v);
                    }
                  },
                  items: [
                    for (final m in prayerCalculationMethods.entries)
                      DropdownMenuItem(
                        value: m.key,
                        child: Text(m.value, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(calculatedTimesNote(loc.methodName), style: muted),
        ],
      ),
    );
  }
}
