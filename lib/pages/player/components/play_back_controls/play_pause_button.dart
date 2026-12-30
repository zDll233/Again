import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/audio/audio_state.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlayPauseButton extends ConsumerStatefulWidget {
  const PlayPauseButton({
    super.key,
    required this.iconSize,
    this.buttonSize = 48.0,
    this.filled = false,
  });

  final double iconSize;
  final double buttonSize;

  /// 是否自带实心圆形底色 (桌面悬浮 Dock 与窄屏悬浮胶囊用)。
  final bool filled;

  @override
  ConsumerState<PlayPauseButton> createState() => _PlayPauseButtonState();
}

class _PlayPauseButtonState extends ConsumerState<PlayPauseButton> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final playerState =
        ref.watch(audioProvider.select((state) => state.playerState));
    final isPlaying =
        ref.watch(voiceItemProvider.select((state) => state.isPlaying));
    final audioNotifier = ref.read(audioProvider.notifier);
    final isCurrentlyPlaying = playerState == AudioPlaybackState.playing;
    final icon =
        isCurrentlyPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded;

    if (widget.filled) {
      final scheme = Theme.of(context).colorScheme;
      final apple = context.appleColors;
      final bgColor = isPlaying
          ? (_hovered
              ? Color.lerp(scheme.primary, Colors.white, 0.08)!
              : scheme.primary)
          : apple.hoverFill;
      final fgColor = isPlaying ? scheme.onPrimary : apple.textTertiary;

      return Tooltip(
        message: isCurrentlyPlaying ? '暂停' : '播放',
        child: MouseRegion(
          cursor:
              isPlaying ? SystemMouseCursors.click : SystemMouseCursors.basic,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() {
            _hovered = false;
            _pressed = false;
          }),
          child: GestureDetector(
            key: const Key('play_pause_button'),
            behavior: HitTestBehavior.opaque,
            onTapDown: isPlaying ? (_) => setState(() => _pressed = true) : null,
            onTapUp: isPlaying ? (_) => setState(() => _pressed = false) : null,
            onTapCancel:
                isPlaying ? () => setState(() => _pressed = false) : null,
            onTap: isPlaying ? audioNotifier.switchPauseResume : null,
            child: AnimatedScale(
              scale: _pressed ? 0.90 : 1.0,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOutCubic,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOutCubic,
                width: widget.buttonSize,
                height: widget.buttonSize,
                decoration: BoxDecoration(
                  color: bgColor,
                  shape: BoxShape.circle,
                  boxShadow: isPlaying
                      ? [
                          BoxShadow(
                            color: scheme.primary.withValues(
                              alpha: apple.isDark ? 0.30 : 0.24,
                            ),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: widget.iconSize, color: fgColor),
              ),
            ),
          ),
        ),
      );
    }

    return Listener(
      onPointerDown: isPlaying ? (_) => setState(() => _pressed = true) : null,
      onPointerUp: isPlaying ? (_) => setState(() => _pressed = false) : null,
      onPointerCancel:
          isPlaying ? (_) => setState(() => _pressed = false) : null,
      child: AnimatedScale(
        scale: _pressed ? 0.92 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: IconButton(
          key: const Key('play_pause_button'),
          tooltip: isCurrentlyPlaying ? '暂停' : '播放',
          onPressed: isPlaying ? audioNotifier.switchPauseResume : null,
          iconSize: widget.iconSize,
          style: IconButton.styleFrom(
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          icon: Icon(icon),
          padding: widget.buttonSize < 48
              ? EdgeInsets.zero
              : const EdgeInsets.all(2.5),
          constraints: BoxConstraints.tightFor(
            width: widget.buttonSize,
            height: widget.buttonSize,
          ),
        ),
      ),
    );
  }
}
