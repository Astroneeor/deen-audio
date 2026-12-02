import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/sakina_tokens.dart';
import '../providers/adhkar_providers.dart';
import 'adhkar_list.dart';
import 'tasbih_counter.dart';

/// Adhkar screen — Morning / Evening tabs with dhikr cards and tasbih counter.
class AdhkarScreen extends ConsumerWidget {
  const AdhkarScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final morningAsync = ref.watch(morningAdhkarProvider);
    final eveningAsync = ref.watch(eveningAdhkarProvider);

    return DefaultTabController(
      length: 2,
      initialIndex: ref.read(adhkarTabProvider),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _FollowTabRequests(),
          // ── Header ──────────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 16, 12),
            child: Row(
              children: [
                Expanded(child: Text('Adhkar', style: context.display(26))),
                Tooltip(
                  message: 'Open Tasbih Counter',
                  child: IconButton(
                    icon: const Icon(Icons.radio_button_unchecked_outlined),
                    color: context.sk.accentText,
                    iconSize: 22,
                    onPressed: () => showTasbihCounter(context),
                  ),
                ),
              ],
            ),
          ),

          // ── Tab bar ─────────────────────────────────────────────────────────
          TabBar(
            isScrollable: false,
            tabs: [
              Tab(text: 'Morning'),
              Tab(text: 'Evening'),
            ],
            indicatorColor: context.sk.accentText,
            labelColor: context.sk.accentText,
            unselectedLabelColor: context.sk.textMuted,
            labelStyle: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            unselectedLabelStyle: TextStyle(fontSize: 13),
            indicatorSize: TabBarIndicatorSize.label,
            dividerColor: context.sk.rule,
          ),

          // ── Content ─────────────────────────────────────────────────────────
          Expanded(
            child: TabBarView(
              children: [
                AdhkarList(adhkarAsync: morningAsync),
                AdhkarList(adhkarAsync: eveningAsync),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Invisible: moves the tabs when [adhkarTabProvider] changes (Home's
/// "today's adhkar" card), and records the user's own tab choice there.
class _FollowTabRequests extends ConsumerStatefulWidget {
  const _FollowTabRequests();

  @override
  ConsumerState<_FollowTabRequests> createState() => _FollowTabRequestsState();
}

class _FollowTabRequestsState extends ConsumerState<_FollowTabRequests> {
  TabController? _tabs;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tabs?.removeListener(_record);
    _tabs = DefaultTabController.of(context)..addListener(_record);
  }

  void _record() {
    final i = _tabs!.index;
    if (!_tabs!.indexIsChanging && ref.read(adhkarTabProvider) != i) {
      ref.read(adhkarTabProvider.notifier).state = i;
    }
  }

  @override
  void dispose() {
    _tabs?.removeListener(_record);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(adhkarTabProvider, (_, i) {
      if (_tabs != null && _tabs!.index != i) _tabs!.animateTo(i);
    });
    return const SizedBox.shrink();
  }
}
