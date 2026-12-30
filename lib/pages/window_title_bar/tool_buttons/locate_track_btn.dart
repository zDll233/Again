import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 定位当前播放音轨 (标题栏)。
class LocateTrackBtn extends ConsumerWidget {
  const LocateTrackBtn({
    super.key,
    this.buttonWidth = 34.0,
    this.buttonHeight = 34.0,
  });

  final double buttonWidth;
  final double buttonHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apple = context.appleColors;
    return IconButton(
      onPressed: ref.read(uiServiceProvider).onLocateBtnPressed,
      style: IconButton.styleFrom(
        hoverColor: apple.hoverFill,
        highlightColor: apple.selectedFill,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      iconSize: 19,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(
        width: buttonWidth,
        height: buttonHeight,
      ),
      tooltip: '定位到当前音轨',
      icon: Icon(
        Icons.my_location_rounded,
        color: apple.textSecondary,
      ),
    );
  }
}
