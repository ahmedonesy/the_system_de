// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'core/theme/arise_theme.dart';
import 'presentation/screens/home_shell.dart';
import 'presentation/state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppController.instance.initialize();
  runApp(const AriseSystemDeApp());
}

class AriseSystemDeApp extends StatelessWidget {
  const AriseSystemDeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ARISE • THE SYSTEM DE',
      debugShowCheckedModeBanner: false,
      theme: AriseTheme.dark(),
      home: const HomeShell(),
    );
  }
}
