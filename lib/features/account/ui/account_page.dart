import 'package:flutter/material.dart';

import '../../../core/theme/sakina_tokens.dart';
import 'account_tile.dart';

/// Account and sync on a page of its own: where "Account" on the compact
/// layout's More page leads. The desktop layout has the same tile inside
/// Settings.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  @override
  Widget build(BuildContext context) {
    final sk = context.sk;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(SakinaShape.space4),
      child: Container(
        decoration: BoxDecoration(
          color: sk.surface,
          borderRadius: SakinaShape.radius,
          border: Border.all(color: sk.rule),
        ),
        child: const AccountTile(),
      ),
    );
  }
}
