import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app_shell.dart';
import 'core/theme/app_theme.dart';

void main() => runApp(const ProviderScope(child: HueDiMoApp()));

class HueDiMoApp extends StatelessWidget {
  const HueDiMoApp({super.key, this.showTiles = true});

  final bool showTiles;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HueDiMo',
      debugShowCheckedModeBanner: false,
      theme: buildHueDiMoTheme(),
      home: AppShell(showTiles: showTiles),
    );
  }
}
