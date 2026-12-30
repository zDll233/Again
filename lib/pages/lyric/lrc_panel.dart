import 'dart:math' as math;

import 'package:again/pages/lyric/components/empty_lyric.dart';
import 'package:again/pages/lyric/components/lyric_builder.dart';
import 'package:again/pages/lyric/components/lyric_panel_controls.dart';
import 'package:again/pages/lyric/components/voice_item_title.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 窄屏顶部拖拽指示小胶囊区域高度 (8 top + 4.5 bar + 4 bottom)。
const double kNarrowDragHandleHeight = 16.5;

class LyricPanel extends ConsumerWidget {
  const LyricPanel({super.key, this.topInset = 0});

  /// 状态栏高度 (SafeArea 外的真实值; 面板内 MediaQuery 读不到)。
  final double topInset;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasAudioSource =
        ref.watch(voiceItemProvider.select((state) => state.isPlaying));
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final apple = context.appleColors;

    if (!hasAudioSource) {
      if (!isNarrow) {
        return Stack(
          children: [
            const Positioned.fill(child: EmptyLyric(noAudio: true)),
            Positioned(
              top: 12,
              right: 20,
              child: _CollapseLyricButton(
                onPressed: () =>
                    ref.read(miscUIProvider.notifier).hideLyricPanel(),
              ),
            ),
          ],
        );
      }
      return Column(
        children: [
          _buildNarrowDragHandle(apple),
          const Expanded(child: EmptyLyric(noAudio: true)),
        ],
      );
    }

    if (!isNarrow) {
      // 宽屏桌面: Apple Music 左右分栏 + 右上角低存在感圆角收起按钮
      return Stack(
        children: [
          const Positioned.fill(child: LyricBuilder()),
          Positioned(
            top: 12,
            right: 20,
            child: _CollapseLyricButton(
              onPressed: () =>
                  ref.read(miscUIProvider.notifier).hideLyricPanel(),
            ),
          ),
        ],
      );
    }

    // 窄屏移动端: 顶部拖拽指示小胶囊 + 曲目/作品标题行 + 队列圆润按钮 + 封面/歌词页 + 底部控制区
    final titleHeight =
        math.max(MediaQuery.sizeOf(context).height * 0.064, 58.0);
    return Column(
      children: [
        _buildNarrowDragHandle(apple),
        SizedBox(
          height: titleHeight,
          child: Row(
            children: [
              const SizedBox(width: 22),
              const Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: VoiceItemTitle(
                    showWorkSubtitle: true,
                    defaultTitleSize: 17.5,
                    defaultTitleWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                key: const Key('queue_button'),
                tooltip: '打开正在播放的音轨列表',
                iconSize: 22,
                padding: EdgeInsets.zero,
                constraints:
                    const BoxConstraints.tightFor(width: 40, height: 40),
                style: IconButton.styleFrom(
                  backgroundColor: apple.hoverFill,
                  foregroundColor: apple.textPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () {
                  // 先恢复播放中的作品和音轨, 再稳定切到音轨页。
                  ref.read(uiServiceProvider).openTracksPanel();
                },
                icon: const Icon(Icons.queue_music_rounded),
              ),
              const SizedBox(width: 14),
            ],
          ),
        ),
        // 标题和底部控制区固定在 PageView 外, 横向切换时只有封面/歌词移动。
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: LyricBuilder(
                  topInset: topInset + kNarrowDragHandleHeight,
                ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 24,
                child: SizedBox(
                  height: lyricPanelControlsHeight,
                  child: LyricPanelControls(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNarrowDragHandle(AppleColors apple) {
    return Padding(
      padding: const EdgeInsets.only(top: 8, bottom: 4),
      child: Center(
        child: Container(
          key: const Key('lyric_drag_handle'),
          width: 36,
          height: 4.5,
          decoration: BoxDecoration(
            color: apple.textTertiary,
            borderRadius: BorderRadius.circular(2.25),
          ),
        ),
      ),
    );
  }
}

/// 桌面沉浸式歌词页右上角低存在感圆角收起按钮。
class _CollapseLyricButton extends StatefulWidget {
  const _CollapseLyricButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_CollapseLyricButton> createState() => _CollapseLyricButtonState();
}

class _CollapseLyricButtonState extends State<_CollapseLyricButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    return Tooltip(
      message: '收起歌词',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          key: const Key('lyric_close_button'),
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: _hovered ? apple.selectedFill : apple.hoverFill,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: apple.hairline, width: 0.5),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 22,
              color: _hovered ? apple.textPrimary : apple.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
