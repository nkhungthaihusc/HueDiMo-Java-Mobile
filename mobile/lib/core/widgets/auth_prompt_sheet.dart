import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/account/auth_provider.dart';
import '../../features/account/login_screen.dart';

Future<bool> ensureSignedIn(
  BuildContext context,
  WidgetRef ref, {
  required String reason,
}) async {
  final current = ref.read(authProvider).value;
  if (current != null) return true;

  final wantsLogin = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Cần đăng nhập', style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(reason, style: theme.textTheme.bodyMedium),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(sheetContext).pop(true),
                child: const Text('Đăng nhập'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(sheetContext).pop(false),
                child: const Text('Để sau'),
              ),
            ],
          ),
        ),
      );
    },
  );

  if (wantsLogin != true || !context.mounted) return false;
  final loggedIn = await Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => LoginScreen(reason: reason)),
  );
  return loggedIn == true && ref.read(authProvider).value != null;
}
