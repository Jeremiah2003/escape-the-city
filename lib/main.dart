import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/splash_screen.dart';
import 'services/audio_service.dart';
import 'services/save_service.dart';
import 'state/game_controller.dart';
import 'theme/city_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  final controller = GameController(
    saveService: SaveService(),
    audioService: AudioService(),
  );

  runApp(EscapeTheCityApp(controller: controller));
}

class EscapeTheCityApp extends StatelessWidget {
  const EscapeTheCityApp({super.key, required this.controller});

  final GameController controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Escape The City',
      debugShowCheckedModeBanner: false,
      theme: CityTheme.buildTheme(),
      home: SplashScreen(controller: controller),
    );
  }
}
