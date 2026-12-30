import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:again/common/const.dart';
import 'package:again/pages/player/components/play_back_controls/channel_swap_button.dart';
import 'package:again/pages/player/components/play_back_controls/cover_lyric_button.dart';
import 'package:again/pages/player/components/play_back_controls/next_button.dart';
import 'package:again/pages/player/components/play_back_controls/play_pause_button.dart';
import 'package:again/pages/player/components/play_back_controls/playback_controls.dart';
import 'package:again/pages/player/components/play_back_controls/playback_mode_button.dart';
import 'package:again/pages/player/components/play_back_controls/show_lryic_button.dart';
import 'package:again/pages/player/components/progress_bar.dart';
import 'package:again/pages/player/components/time_display.dart';
import 'package:again/pages/player/components/volume_control.dart';
import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

class PlayerWidget extends ConsumerWidget {
  const PlayerWidget({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final effect =
        ref.watch(windowEffectProvider).valueOrNull ?? WINDOW_EFFECT_ACRYLIC;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    if (isNarrow) {
      return _buildNarrowCapsule(context, ref);
    }
    return _buildWideDock(context, effect);
  }

  /// 窄屏移动端: 悬浮毛玻璃胶囊 (高 68px, 左右留白 14px, 圆角 34px),
  /// 底部 2px 极细圆角进度线, 上滑/点击空白打开歌词面板。
  Widget _buildNarrowCapsule(BuildContext context, WidgetRef ref) {
    const capsuleHeight = 68.0;
    const horizontalMargin = 14.0;
    final screenW = MediaQuery.sizeOf(context).width;
    final capsuleWidth = math.max(screenW - horizontalMargin * 2, 0.0);
    final duration = ref.watch(audioProvider.select((state) => state.duration));
    final position = ref.watch(audioProvider.select((state) => state.position));
    final progress = (duration == Duration.zero || position == Duration.zero)
        ? 0.0
        : (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final isDark = apple.isDark;

    return Center(
      child: SizedBox(
        width: capsuleWidth,
        height: capsuleHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(capsuleHeight / 2),
            border: Border.all(color: apple.hairline, width: 0.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.12),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(capsuleHeight / 2),
            child: Stack(
              children: [
                // 纯净半透明高斯模糊底 (移动端可用 BackdropFilter 模糊列表内容)
                Positioned.fill(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: ColoredBox(
                      color: isDark
                          ? const Color(0xCC1E1E22)
                          : const Color(0xE0FFFFFF),
                    ),
                  ),
                ),
                // 主体内容行: 44x44 圆角封面 + 曲名/作品名 + 播放/下一曲
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _buildNarrowContent(context, ref),
                  ),
                ),
                // 贴合胶囊底部的 2px 极细圆角进度线
                Positioned(
                  left: 28,
                  right: 28,
                  bottom: 2,
                  child: IgnorePointer(
                    child: SizedBox(
                      height: 2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: apple.hairline,
                          borderRadius: BorderRadius.circular(1),
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: progress,
                            heightFactor: 1.0,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: BorderRadius.circular(1),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 窄屏胶囊内部行: 保持点击/上滑开歌词手势完整。
  Widget _buildNarrowContent(BuildContext context, WidgetRef ref) {
    void openLyric() =>
        ref.read(miscUIProvider.notifier).toggleShowLyricPanel();
    final screenHeight = MediaQuery.sizeOf(context).height;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: openLyric,
      onVerticalDragUpdate: (details) {
        ref.read(lyricPanelProgressProvider.notifier).state =
            (ref.read(lyricPanelProgressProvider) -
                    (details.primaryDelta ?? 0) / screenHeight)
                .clamp(0.0, 1.0);
      },
      onVerticalDragEnd: (details) {
        final v = details.primaryVelocity ?? 0;
        final p = ref.read(lyricPanelProgressProvider);
        final open = v < -300 ? true : (v > 300 ? false : p >= 0.35);
        final show = ref.read(miscUIProvider).showLyricPanel;
        if (open != show) {
          ref.read(miscUIProvider.notifier).toggleShowLyricPanel();
        } else {
          ref.read(lyricPanelAnimateRequestProvider.notifier).state =
              open ? 1.0 : 0.0;
        }
      },
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CoverLyricButton(size: 44, borderRadius: 10, showShadow: true),
          SizedBox(width: 10),
          Expanded(child: _PlayerTrackInfo(isNarrow: true)),
          SizedBox(width: 6),
          PlayPauseButton(iconSize: 22, buttonSize: 38, filled: true),
          SizedBox(width: 2),
          NextButton(iconSize: 22, buttonSize: 34),
        ],
      ),
    );
  }

  /// 桌面宽屏: 现代底部悬浮圆角毛玻璃 Dock (高 74px, 外边距 16/0/16/12, 圆角 18px)。
  Widget _buildWideDock(BuildContext context, String windowEffect) {
    const dockHeight = 74.0;
    const dockRadius = 18.0;
    final apple = context.appleColors;
    final isDark = apple.isDark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: SizedBox(
        height: dockHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: apple.dockBackgroundFor(windowEffect),
            borderRadius: BorderRadius.circular(dockRadius),
            border: Border.all(color: apple.hairline, width: 0.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.36 : 0.09),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
              if (!isDark)
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(dockRadius),
            child: Stack(
              children: [
                // 空白区域拖动窗口 (Windows 专属): DragToMoveArea 放最底层,
                // 控件命中优先; 不包住按钮, 避免双击手势拖慢单击响应。
                if (Platform.isWindows)
                  const Positioned.fill(
                    child: DragToMoveArea(child: SizedBox.expand()),
                  ),
                // 顶部极淡高光边 (深色下勾勒立体厚度)
                if (isDark)
                  Positioned(
                    top: 0,
                    left: 18,
                    right: 18,
                    child: IgnorePointer(
                      child: Container(
                        height: 0.5,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.14),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final tight = constraints.maxWidth < 740;
                      final iconBtnSize = tight ? 28.0 : 32.0;
                      final rightGap = tight ? 2.0 : 4.0;
                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // 左区 (flex: 3): 48x48 圆角封面 + 曲名 + 作品名
                          const Flexible(
                            flex: 3,
                            child: Row(
                              children: [
                                CoverLyricButton(
                                  size: 48,
                                  borderRadius: 10,
                                  showShadow: true,
                                ),
                                SizedBox(width: 12),
                                Expanded(
                                  child: _PlayerTrackInfo(isNarrow: false),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: tight ? 8 : 16),
                          // 中区 (flex: 4): 上排控制按钮 + 下排时间与进度条
                          Flexible(
                            flex: 4,
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const PlaybackControls(),
                                const SizedBox(height: 2),
                                Row(
                                  children: [
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minWidth: tight ? 32 : 36,
                                      ),
                                      child: const Align(
                                        alignment: Alignment.centerRight,
                                        child: PositionTimeText(
                                          fontSize: 11,
                                          showPlaceholder: true,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Expanded(
                                      child: ProgressBar(compact: true),
                                    ),
                                    const SizedBox(width: 6),
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        minWidth: tight ? 32 : 36,
                                      ),
                                      child: const Align(
                                        alignment: Alignment.centerLeft,
                                        child: DurationTimeText(
                                          fontSize: 11,
                                          showPlaceholder: true,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: tight ? 8 : 16),
                          // 右区 (flex: 3): L⇄R 状态胶囊 + 循环 + 歌词 + 紧凑音量条
                          Flexible(
                            flex: 3,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                const ChannelSwapButton(
                                  iconSize: 16,
                                  buttonSize: 28,
                                  pillStyle: true,
                                ),
                                SizedBox(width: rightGap),
                                PlaybackModeButton(
                                  iconSize: 18,
                                  buttonSize: iconBtnSize,
                                ),
                                SizedBox(width: tight ? 0 : 2),
                                ShowLryicButton(
                                  iconSize: 18,
                                  buttonSize: iconBtnSize,
                                ),
                                SizedBox(width: rightGap),
                                Flexible(
                                  child: VolumeControl(
                                    maxSliderWidth: tight ? 56.0 : 84.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 播放器曲目信息 (左区 / 窄屏胶囊共用), 切歌时以柔和淡入淡出过渡。
class _PlayerTrackInfo extends ConsumerWidget {
  const _PlayerTrackInfo({required this.isNarrow});

  final bool isNarrow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final item =
        ref.watch(voiceItemProvider.select((state) => state.cachedPlayingItem));
    final work =
        ref.watch(voiceWorkProvider.select((state) => state.cachedPlayingItem));
    final hasTrack = item != null && item.title.isNotEmpty;
    final title = hasTrack ? item.title : '未播放';
    final subtitle = work?.title.isNotEmpty == true
        ? work!.title
        : (isNarrow ? '点击或上滑查看歌词' : '从媒体库选择音轨');
    final apple = context.appleColors;

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.centerLeft,
        children: [
          ...previousChildren,
          if (currentChild != null) currentChild,
        ],
      ),
      child: Column(
        key: ValueKey('$title\n$subtitle'),
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: hasTrack ? apple.textPrimary : apple.textSecondary,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w400,
              color: hasTrack ? apple.textSecondary : apple.textTertiary,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}
