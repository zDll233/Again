import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ShowLryicButton extends ConsumerWidget {
  const ShowLryicButton({
    super.key,
    required this.iconSize,
    this.buttonSize = 36.0,
  });

  final double iconSize;
  final double buttonSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showLyricPanel =
        ref.watch(miscUIProvider.select((state) => state.showLyricPanel));
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;

    return IconButton(
      key: const Key('lyric_button'),
      onPressed: ref.read(miscUIProvider.notifier).toggleShowLyricPanel,
      iconSize: iconSize,
      tooltip: showLyricPanel ? '收起歌词' : '打开歌词',
      color: showLyricPanel ? scheme.primary : apple.textSecondary,
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        backgroundColor: showLyricPanel
            ? scheme.primary.withValues(alpha: apple.isDark ? 0.16 : 0.11)
            : Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(
        width: buttonSize,
        height: buttonSize,
      ),
      icon: const Icon(Icons.lyrics_rounded),
    );
  }
}
