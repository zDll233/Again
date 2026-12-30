import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class PrevButton extends ConsumerWidget {
  const PrevButton({
    super.key,
    required this.iconSize,
    this.buttonSize = 48.0,
  });

  final double iconSize;
  final double buttonSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isPlaying =
        ref.watch(voiceItemProvider.select((state) => state.isPlaying));
    final audioNotifier = ref.read(audioProvider.notifier);
    final apple = context.appleColors;
    return IconButton(
      key: const Key('prev_button'),
      tooltip: '上一曲',
      onPressed: isPlaying ? audioNotifier.playPrev : null,
      iconSize: iconSize,
      color: apple.textPrimary,
      disabledColor: apple.textTertiary,
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: const Icon(Icons.skip_previous_rounded),
      padding: buttonSize < 48 ? EdgeInsets.zero : const EdgeInsets.all(2.5),
      constraints: BoxConstraints.tightFor(
        width: buttonSize,
        height: buttonSize,
      ),
    );
  }
}
