import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/audio/audio_state.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PlaybackModeButton extends ConsumerWidget {
  const PlaybackModeButton({
    super.key,
    required this.iconSize,
    this.buttonSize = 48.0,
  });

  final double iconSize;
  final double buttonSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playbackMode =
        ref.watch(audioProvider.select((state) => state.playbackMode));
    final audioNotifier = ref.read(audioProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;

    final (IconData icon, String tooltip, bool highlighted) =
        switch (playbackMode) {
      PlaybackMode.sequentialPlay => (Icons.repeat_rounded, '列表循环', false),
      PlaybackMode.singleRepeat => (Icons.repeat_one_rounded, '单曲循环', true),
      PlaybackMode.shufflePlay => (Icons.shuffle_rounded, '随机播放', true),
    };

    return IconButton(
      key: const Key('playback_mode_button'),
      tooltip: tooltip,
      onPressed: audioNotifier.onPlaybackModePressed,
      iconSize: iconSize,
      color: highlighted ? scheme.primary : apple.textSecondary,
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: Icon(icon),
      padding: buttonSize < 48 ? EdgeInsets.zero : null,
      constraints: BoxConstraints.tightFor(
        width: buttonSize,
        height: buttonSize,
      ),
    );
  }
}
