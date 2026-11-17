import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../../../core/theme/app_fonts.dart';
import '../data/adhkar_repository.dart';
import '../../../shared/widgets/shimmer_box.dart';

/// Scrollable list of dhikr cards for a single session (morning or evening).
class AdhkarList extends ConsumerWidget {
  /// Either [morningAdhkarProvider] or [eveningAdhkarProvider].
  final AsyncValue<List<Dhikr>> adhkarAsync;

  const AdhkarList({super.key, required this.adhkarAsync});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return adhkarAsync.when(
      data: (adhkar) => adhkar.isEmpty
          ? const _EmptyState()
          : ListView.separated(
              padding: const EdgeInsets.all(20),
              itemCount: adhkar.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, i) => _DhikrCard(dhikr: adhkar[i]),
            ),
      loading: () => const _AdhkarSkeleton(),
      error: (e, _) => Center(
        child: Text(
          'Error loading adhkar: $e',
          style: TextStyle(color: context.sk.alertText),
        ),
      ),
    );
  }
}

// ── Dhikr card ────────────────────────────────────────────────────────────────

class _DhikrCard extends StatelessWidget {
  final Dhikr dhikr;
  const _DhikrCard({required this.dhikr});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.sk.surface,
        borderRadius: SakinaShape.radius,
        border: Border.all(color: context.sk.rule),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title row
          Row(
            children: [
              Expanded(
                child: Text(
                  dhikr.title,
                  style: TextStyle(
                    color: context.sk.text,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (dhikr.count > 1)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: context.sk.brassText.withValues(alpha: 0.12),
                    borderRadius: SakinaShape.radius,
                    border: Border.all(
                      color: context.sk.brassText.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    '×${dhikr.count}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: context.sk.brassText,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Arabic text
          Directionality(
            textDirection: TextDirection.rtl,
            child: Text(
              dhikr.arabic,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontFamily: AppFonts.quranText,
                fontSize: 20,
                height: 1.9,
                color: context.sk.text,
              ),
            ),
          ),

          // Transliteration
          if (dhikr.transliteration != null) ...[
            const SizedBox(height: 8),
            Text(
              dhikr.transliteration!,
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
                color: context.sk.textMuted,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],

          // Translation (optional — Arabic-only sources have no translation)
          if (dhikr.translation != null) ...[
            const SizedBox(height: 6),
            Text(
              dhikr.translation!,
              style: TextStyle(
                fontSize: 13,
                height: 1.55,
                color: context.sk.textMuted,
              ),
            ),
          ],

          // Reference
          if (dhikr.reference != null) ...[
            const SizedBox(height: 10),
            Text(
              dhikr.reference!,
              style: TextStyle(fontSize: 12, color: context.sk.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

// ── Empty / skeleton states ───────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  const _EmptyState();
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            size: 56,
            color: context.sk.brassText.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'No adhkar found',
            style: TextStyle(color: context.sk.textMuted),
          ),
        ],
      ),
    );
  }
}

class _AdhkarSkeleton extends StatelessWidget {
  const _AdhkarSkeleton();
  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: 4,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, __) => const _CardSkeleton(),
    );
  }
}

class _CardSkeleton extends StatelessWidget {
  const _CardSkeleton();
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.sk.surface,
        borderRadius: SakinaShape.radius,
        border: Border.all(color: context.sk.rule),
      ),
      padding: const EdgeInsets.all(18),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ShimmerBox(width: 160, height: 14),
          SizedBox(height: 14),
          ShimmerBox(width: double.infinity, height: 26),
          SizedBox(height: 6),
          ShimmerBox(width: double.infinity, height: 14),
          SizedBox(height: 4),
          ShimmerBox(width: 200, height: 14),
        ],
      ),
    );
  }
}
