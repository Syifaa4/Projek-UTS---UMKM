import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'config/dependencies.dart';
import 'ui/core/theme/theme_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final tema = ThemeController();
  await tema.muat();
  runApp(
    ChangeNotifierProvider.value(
      value: tema,
      child: const AppDependencies(child: DagiraApp()),
    ),
  );
}
