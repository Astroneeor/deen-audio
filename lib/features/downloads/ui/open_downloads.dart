import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router.dart';
import '../providers/downloads_tabs.dart';

export '../providers/downloads_tabs.dart' show DownloadsTab;

/// Goes to Downloads with [tab] showing, so a link that named what it was
/// for lands on it. A shelf this build does not have leaves the screen on
/// the tab it was on.
void openDownloads(BuildContext context, WidgetRef ref, DownloadsTab tab) {
  ref.read(downloadsTabRequestProvider.notifier).state = tab;
  context.go(AppRoutes.downloads);
}
