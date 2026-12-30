import 'package:again/pages/player/components/play_back_controls/cover_lyric_button.dart';
import 'package:again/pages/player/components/play_back_controls/next_button.dart';
import 'package:again/pages/player/components/play_back_controls/play_pause_button.dart';
import 'package:again/pages/player/components/play_back_controls/playback_mode_button.dart';
import 'package:again/pages/player/components/play_back_controls/prev_button.dart';
import 'package:flutter/material.dart';

/// 播放控制按钮组:
/// - 桌面宽屏: 克制比例的「上一曲 / 34px 实心播放圆钮 / 下一曲」;
/// - 窄屏兜底: 紧凑居中的播放控制行。
class PlaybackControls extends StatelessWidget {
  const PlaybackControls({super.key});

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    if (isNarrow) {
      return const SizedBox(
        height: 52.0,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CoverLyricButton(size: 34, borderRadius: 8),
            SizedBox(width: 16),
            PrevButton(iconSize: 24, buttonSize: 36),
            SizedBox(width: 10),
            PlayPauseButton(iconSize: 24, buttonSize: 40, filled: true),
            SizedBox(width: 10),
            NextButton(iconSize: 24, buttonSize: 36),
            SizedBox(width: 16),
            PlaybackModeButton(iconSize: 20, buttonSize: 36),
          ],
        ),
      );
    }

    return const SizedBox(
      height: 36.0,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PrevButton(iconSize: 20, buttonSize: 30),
          SizedBox(width: 8),
          PlayPauseButton(iconSize: 20, buttonSize: 34, filled: true),
          SizedBox(width: 8),
          NextButton(iconSize: 20, buttonSize: 30),
        ],
      ),
    );
  }
}
