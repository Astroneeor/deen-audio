import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../../../core/config/app_info.dart';
import '../../../core/theme/sakina_tokens.dart';
import '../../prayer/providers/prayer_providers.dart';
import '../../settings/providers/location_settings.dart';
import '../../settings/ui/about_tiles.dart';
import '../../updates/providers/update_providers.dart';
import '../data/home_time.dart';

/// The line under Home's greeting: today's date and the next prayer for
/// the chosen place, or, until a place is set, a calm prompt to set one.
/// A newer version, when there is one, gets a quiet line of its own.
class HomeStatusLine extends ConsumerWidget {
  const HomeStatusLine({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sk = context.sk;
    final now = ref.watch(clockProvider)();
    final schedule = ref.watch(prayerScheduleProvider);
    final location = ref.watch(locationSettingsProvider);
    final muted = TextStyle(color: sk.textMuted, fontSize: 13);
    final next = schedule == null
        ? null
        : '${_cap(schedule.next.name)} at '
              '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(schedule.nextTime))}';
    final place = location.placeName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              [
                formatDay(now),
                if (next != null) place == null ? next : '$next in $place',
              ].join(' · '),
              style: muted,
            ),
            if (!location.hasLocation) ...[
              Text(' · ', style: muted),
              _Link(
                'Set your city for prayer times',
                onTap: () => context.go(AppRoutes.prayer),
              ),
            ],
          ],
        ),
        const _UpdateLine(),
      ],
    );
  }

  static String _cap(String s) =>
      s.isEmpty ? s : '${s[0].toUpperCase()}${s.substring(1)}';
}

/// "Version X is available", with a way to open the release page and to
/// dismiss the line. Takes no room when there is nothing to say.
class _UpdateLine extends ConsumerWidget {
  const _UpdateLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(updateControllerProvider).available;
    if (version == null) return const SizedBox.shrink();
    final muted = TextStyle(color: context.sk.textMuted, fontSize: 13);
    return Padding(
      padding: const EdgeInsets.only(top: SakinaShape.space1),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          _Link(
            'Version $version is available',
            onTap: () => openOrCopyLink(context, ref, AppInfo.releasesPage),
          ),
          Text(' · ', style: muted),
          _Link(
            'Dismiss',
            onTap: ref.read(updateControllerProvider.notifier).dismiss,
          ),
        ],
      ),
    );
  }
}

/// A quiet inline link: muted and underlined, so the cards below keep the
/// screen's one accent.
class _Link extends StatelessWidget {
  const _Link(this.text, {required this.onTap});

  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Semantics(
      link: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: SakinaShape.radius,
        // Small text, but tall enough to tap on a phone.
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Align(
            alignment: Alignment.centerLeft,
            widthFactor: 1,
            child: Text(
              text,
              style: TextStyle(
                color: sk.text,
                fontSize: 13,
                decoration: TextDecoration.underline,
                decorationColor: sk.textMuted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
