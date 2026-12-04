import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/sakina_tokens.dart';
import 'web_host.dart';

/// Sits above the router (MaterialApp.builder). In the web app it tells the
/// widgets below where the notch and home indicator are: the page's
/// safe-area insets (see [WebHost.safeArea]; Flutter's web engine reports
/// none) become [MediaQuery]'s padding, so `SafeArea` and the shell's bars
/// keep clear of them while their backgrounds still reach the screen's
/// edges. It also shows one quiet line when a new version is ready. On
/// desktop it adds nothing to the tree.
class WebHostScope extends ConsumerWidget {
  const WebHostScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final host = ref.watch(webHostProvider);
    return ListenableBuilder(
      listenable: Listenable.merge([host.safeArea, host.updateReady]),
      builder: (context, _) {
        final insets = host.safeArea.value;
        final update = host.updateReady.value;
        if (insets == EdgeInsets.zero && !update) return child;
        final media = MediaQuery.of(context);
        final padded = media.copyWith(
          padding: _larger(media.padding, insets),
          viewPadding: _larger(media.viewPadding, insets),
        );
        if (!update) return MediaQuery(data: padded, child: child);
        return MediaQuery(
          data: padded,
          child: ColoredBox(
            color: context.sk.bg,
            child: Column(
              children: [
                // The line below takes the home-indicator padding.
                Expanded(
                  child: MediaQuery(
                    data: padded.removePadding(removeBottom: true),
                    child: child,
                  ),
                ),
                UpdateReadyLine(onReload: host.applyUpdate),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The larger of two insets, side by side.
EdgeInsets _larger(EdgeInsets a, EdgeInsets b) => EdgeInsets.fromLTRB(
  a.left > b.left ? a.left : b.left,
  a.top > b.top ? a.top : b.top,
  a.right > b.right ? a.right : b.right,
  a.bottom > b.bottom ? a.bottom : b.bottom,
);

/// "Update ready — reload": one tappable line under the app, no dialog,
/// padded above the home indicator.
class UpdateReadyLine extends StatelessWidget {
  const UpdateReadyLine({super.key, required this.onReload});

  final VoidCallback onReload;

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return Material(
      color: sk.surface,
      child: InkWell(
        onTap: onReload,
        child: SafeArea(
          top: false,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 44),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: sk.rule)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Text.rich(
              TextSpan(
                text: 'Update ready — ',
                style: TextStyle(color: sk.textMuted, fontSize: 13),
                children: [
                  TextSpan(
                    text: 'reload',
                    style: TextStyle(
                      color: sk.accentText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}
