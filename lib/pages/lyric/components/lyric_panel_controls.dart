import 'package:again/pages/player/components/play_back_controls/channel_swap_button.dart';
import 'package:again/pages/player/components/play_back_controls/next_button.dart';
import 'package:again/pages/player/components/play_back_controls/play_pause_button.dart';
import 'package:again/pages/player/components/play_back_controls/playback_mode_button.dart';
import 'package:again/pages/player/components/play_back_controls/prev_button.dart';
import 'package:again/pages/player/components/progress_bar.dart';
import 'package:again/pages/player/components/time_display.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 窄屏歌词界面底部控制区:
/// 进度条 + 等宽时间文字 + 五个圆润核心控制按钮 (循环 / 上一曲 / 强调色实心播放圆钮 / 下一曲 / 声道互换)。
/// 「打开音轨列表」按钮位于歌词标题行右侧 (见 lrc_panel.dart)。
const double lyricPanelControlsHeight = 142.0;

class LyricPanelControls extends ConsumerWidget {
  const LyricPanelControls({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 进度条: 40dp 垂直居中热区, 上下两侧均易点按/拖动 seek
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: ProgressBar(),
        ),
        // 等宽时间: 左当前 / 右总时长 (FontFeature.tabularFigures)
        const SizedBox(
          height: 22,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                PositionTimeText(fontSize: 11.5, showPlaceholder: true),
                Spacer(),
                DurationTimeText(fontSize: 11.5, showPlaceholder: true),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        // 五个圆润控制键: 中间采用带按压弹簧缩放的强调色实心播放圆钮
        const SizedBox(
          height: 64,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              PlaybackModeButton(iconSize: 22, buttonSize: 44),
              PrevButton(iconSize: 32, buttonSize: 44),
              PlayPauseButton(iconSize: 34, buttonSize: 58, filled: true),
              NextButton(iconSize: 32, buttonSize: 44),
              ChannelSwapButton(iconSize: 22, buttonSize: 44),
            ],
          ),
        ),
      ],
    );
  }
}
