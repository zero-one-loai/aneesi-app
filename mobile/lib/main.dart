import 'package:flutter/material.dart';
import 'app/app.dart';
import 'app/app_controller.dart';
import 'core/services/quran_audio_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final controller = AppController();
  await controller.load();
  await QuranAudioController.instance.init();
  runApp(AneesiApp(controller: controller));
}
