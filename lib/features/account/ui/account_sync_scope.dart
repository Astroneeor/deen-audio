import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/account_providers.dart';

/// Starts the optional account at launch (restoring a saved session and
/// background sync, if any) and tells it when the app returns to the
/// foreground. Renders [child] unchanged; never blocks startup.
class AccountSyncScope extends ConsumerStatefulWidget {
  const AccountSyncScope({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AccountSyncScope> createState() => _AccountSyncScopeState();
}

class _AccountSyncScopeState extends ConsumerState<AccountSyncScope> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    ref.read(accountControllerProvider.notifier);
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(accountControllerProvider.notifier).onResume(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
