import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'logic/game_state_3d.dart';
import 'logic/audio_service.dart';
import 'screens/game_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  AudioService().init();
  runApp(
    ChangeNotifierProvider(
      create: (context) => GameState3D(),
      child: const SpaceBattleApp(),
    ),
  );
}

class SpaceBattleApp extends StatelessWidget {
  const SpaceBattleApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Space Battle 3D',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        primarySwatch: Colors.blue,
      ),
      home: const GameScreen(),
    );
  }
}
