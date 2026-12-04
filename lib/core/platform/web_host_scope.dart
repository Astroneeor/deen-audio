import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../theme/sakina_tokens.dart';
import 'web_host.dart';

/// Sits above the router (MaterialApp.builder). In the web app it keeps the
/// content out from under the notch and home indicator (the insets come from
/// the page, see [WebHost.safeArea]: Flutter's web engine reports none) and
/// shows one quiet line when a new version is ready. On desktop it adds
/// nothing to the tree.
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
        return ColoredBox(
          color: context.sk.bg,
          child: Padding(
            padding: insets,
            child: Column(
              children: [
                Expanded(child: child),
                if (update) UpdateReadyLine(onReload: host.applyUpdate),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// "Update ready — reload": one tappable line under the app, no dialog.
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
    );
  }
}
