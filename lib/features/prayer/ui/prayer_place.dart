import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../settings/providers/location_settings.dart';
import '../data/prayer_format.dart';
import 'city_picker.dart';

/// Under the Prayer title: which place and method the times are for, so a
/// wrong location is noticed, with a link to change it.
class PrayerPlaceLine extends StatelessWidget {
  const PrayerPlaceLine({super.key, required this.location});

  final LocationSettings location;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Row(
      children: [
        Icon(Icons.place_outlined, size: 14, color: sk.textMuted),
        const SizedBox(width: SakinaShape.space1),
        Flexible(
          child: Text(
            '${location.placeLabel} · ${location.methodName}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: sk.textMuted, fontSize: 13),
          ),
        ),
        TextButton(
          onPressed: () => context.go(AppRoutes.settings),
          style: TextButton.styleFrom(
            foregroundColor: sk.textMuted,
            visualDensity: VisualDensity.compact,
            textStyle: const TextStyle(
              fontFamily: SakinaType.text,
              fontSize: 13,
              decoration: TextDecoration.underline,
            ),
          ),
          child: const Text('Change'),
        ),
      ],
    );
  }
}

/// Shown on the Prayer screen until a location is set: the city search in
/// place, so nobody is sent off to Settings to type coordinates.
class SetCityCard extends StatelessWidget {
  const SetCityCard({super.key});

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: sk.surface,
        borderRadius: SakinaShape.radius,
        border: Border.all(color: sk.rule),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Set your city for prayer times',
            style: TextStyle(
              color: sk.text,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Prayer times and the Qiblah direction are worked out on this '
            'device from where you are. The city list is built in; nothing '
            'is sent anywhere.',
            style: TextStyle(color: sk.textMuted, fontSize: 12),
          ),
          const SizedBox(height: SakinaShape.space3),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: const CityPicker(),
          ),
          const SizedBox(height: SakinaShape.space1),
          Text(
            'Not in the list? Enter coordinates in Settings.',
            style: TextStyle(color: sk.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

/// One muted line under the times: they are calculated, by which method,
/// and the local mosque has the last word.
class CalculatedTimesNote extends StatelessWidget {
  const CalculatedTimesNote({super.key, required this.methodName});

  final String methodName;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: SakinaShape.space1),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.mosque_outlined, size: 16, color: context.sk.textMuted),
        const SizedBox(width: SakinaShape.space2),
        Expanded(
          child: Text(
            calculatedTimesNote(methodName),
            style: TextStyle(color: context.sk.textMuted, fontSize: 12),
          ),
        ),
      ],
    ),
  );
}
