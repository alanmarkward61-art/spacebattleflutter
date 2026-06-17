import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioPlayer _sfxPlayer = AudioPlayer();
  final AudioPlayer _musicPlayer = AudioPlayer(); // For long fanfares or ambient
  final AudioPlayer _ambientPlayer = AudioPlayer(); // For random ambient noises

  final Random _random = Random();
  Timer? _ambientTimer;

  final List<String> _randomSounds = [
    'sounds/random noise 4.wav',
    'sounds/random noise 5.wav',
    'sounds/random sound 1.wav',
    'sounds/random sound 2.wav',
    'sounds/random sound 3.wav',
  ];

  void init() {
    _startAmbientLoop();
  }

  void _startAmbientLoop() {
    // Play a random sound every 10 to 30 seconds
    int delay = 10 + _random.nextInt(21);
    _ambientTimer = Timer(Duration(seconds: delay), () {
      _playAmbient();
      _startAmbientLoop();
    });
  }

  void _playAmbient() {
    String sound = _randomSounds[_random.nextInt(_randomSounds.length)];
    _ambientPlayer.play(AssetSource(sound), volume: 0.4);
  }

  void playHit() {
    _sfxPlayer.play(AssetSource('sounds/hit.wav'));
  }

  void playMiss() {
    _sfxPlayer.play(AssetSource('sounds/miss.wav'));
  }

  void playProbe() {
    _sfxPlayer.play(AssetSource('sounds/firing probe.wav'));
  }

  void playDestroy() {
    _musicPlayer.play(AssetSource('sounds/destroy ship fanfare.wav'));
  }

  void playWin() {
    _musicPlayer.play(AssetSource('sounds/game win fanfare.mp3'));
  }

  void dispose() {
    _ambientTimer?.cancel();
    _sfxPlayer.dispose();
    _musicPlayer.dispose();
    _ambientPlayer.dispose();
  }
}
