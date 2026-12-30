import 'dart:async';
import 'package:again/services/audio/audio_notifier.dart';
import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class KeyEventHandler {
  Timer? _seekTimer;
  Timer? _volumeTimer;
  final WidgetRef ref;
  late final AudioNotifier audioNotifier;

  KeyEventHandler(this.ref) : audioNotifier = ref.read(audioProvider.notifier);

  /// 焦点在文本输入框(搜索框等)时, 不处理全局快捷键, 让输入正常进行。
  bool _isTextInputFocused() {
    final context = FocusManager.instance.primaryFocus?.context;
    if (context == null) {
      return false;
    }
    return context.widget is EditableText ||
        context.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  bool handleKeyEvent(KeyEvent event) {
    // Ctrl+K / Cmd+K: 随时聚焦顶栏全局搜索框 (即使当前正在别的输入或歌词页)
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.keyK &&
        (HardwareKeyboard.instance.isControlPressed ||
            HardwareKeyboard.instance.isMetaPressed)) {
      if (ref.read(miscUIProvider).showLyricPanel) {
        ref.read(miscUIProvider.notifier).hideLyricPanel();
      }
      ref.read(globalSearchFocusRequestProvider.notifier).state++;
      return true;
    }

    if (_isTextInputFocused()) {
      return false;
    }
    if (event is KeyDownEvent) {
      return _handleKeyDownEvent(event);
    } else if (event is KeyUpEvent) {
      return _handleKeyUpEvent(event);
    }
    return false;
  }

  bool _handleKeyDownEvent(KeyDownEvent event) {
    if (HardwareKeyboard.instance.isControlPressed) {
      return _handleControlKeyDownEvent(event);
    } else {
      return _handleNonControlKeyDownEvent(event);
    }
  }

  bool _handleControlKeyDownEvent(KeyDownEvent event) {
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
        audioNotifier.playPrev();
        return true;
      case LogicalKeyboardKey.arrowRight:
        audioNotifier.playNext();
        return true;
      case LogicalKeyboardKey.arrowUp:
        ref.read(miscUIProvider.notifier).showLyricPanel();
        return true;
      case LogicalKeyboardKey.arrowDown:
        ref.read(miscUIProvider.notifier).hideLyricPanel();
        return true;
      default:
        return false;
    }
  }

  bool _handleNonControlKeyDownEvent(KeyDownEvent event) {
    final progressStep = 10000;
    final volumeStep = 0.05;
    switch (event.logicalKey) {
      case LogicalKeyboardKey.space:
        audioNotifier.onPausePressed();
        return true;
      case LogicalKeyboardKey.arrowLeft:
        _startTimer(_seekTimer, () => updateProgress(-progressStep),
            (newTimer) => _seekTimer = newTimer);
        return true;
      case LogicalKeyboardKey.arrowRight:
        _startTimer(_seekTimer, () => updateProgress(progressStep),
            (newTimer) => _seekTimer = newTimer);
        return true;
      case LogicalKeyboardKey.arrowDown:
        _startTimer(_volumeTimer, () => updateVolume(-volumeStep),
            (newTimer) => _volumeTimer = newTimer);
        return true;
      case LogicalKeyboardKey.arrowUp:
        _startTimer(_volumeTimer, () => updateVolume(volumeStep),
            (newTimer) => _volumeTimer = newTimer);
        return true;
      default:
        return false;
    }
  }

  bool _handleKeyUpEvent(KeyUpEvent event) {
    switch (event.logicalKey) {
      case LogicalKeyboardKey.arrowLeft:
      case LogicalKeyboardKey.arrowRight:
        _stopTimer(_seekTimer);
        return true;
      case LogicalKeyboardKey.arrowDown:
      case LogicalKeyboardKey.arrowUp:
        _stopTimer(_volumeTimer);
        return true;
      default:
        return false;
    }
  }

  void updateProgress(int deltaMilliseconds) {
    audioNotifier.seek(Duration(
        milliseconds: ref.read(audioProvider).position.inMilliseconds +
            deltaMilliseconds));
  }

  void updateVolume(double deltaVolume) {
    audioNotifier.setVolume(
        (ref.read(audioProvider).volume + deltaVolume).clamp(0.0, 1.0));
  }

  void _startTimer(
      Timer? timer, void Function() action, void Function(Timer) onTimerUpdate,
      {int initDelay = 400, periodicDelay = 100}) {
    _stopTimer(timer);
    action();

    Timer newTimer = Timer(Duration(milliseconds: initDelay), () {
      Timer periodicTimer =
          Timer.periodic(Duration(milliseconds: periodicDelay), (_) {
        action();
      });
      onTimerUpdate(periodicTimer);
    });
    onTimerUpdate(newTimer);
  }

  void _stopTimer(Timer? timer) {
    timer?.cancel();
    timer = null;
  }
}
