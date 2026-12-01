import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BeepService {
  const BeepService();

  Future<void> playScanBeep() async {
    try {
      await SystemSound.play(SystemSoundType.alert);
    } catch (_) {
      // Ignore in headless tests or environments without audio output.
    }
  }
}

final beepServiceProvider = Provider<BeepService>((ref) {
  return const BeepService();
});
