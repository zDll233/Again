import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 左右声道互换按钮 (ASMR 里作品录反时用)。
///
/// 点击后立即生效: 播放不中断、进度不变, 由原生播放引擎在 PCM 层交换
/// 左右声道; 开关状态写入 config.json, 切歌/重启后保持。
class ChannelSwapButton extends ConsumerStatefulWidget {
  const ChannelSwapButton({
    super.key,
    required this.iconSize,
    this.buttonSize = 48.0,
    this.pillStyle = false,
  });

  final double iconSize;
  final double buttonSize;

  /// 是否呈现为精致紧凑的 `L⇄R` 状态胶囊 (桌面悬浮 Dock 用)。
  final bool pillStyle;

  @override
  ConsumerState<ChannelSwapButton> createState() => _ChannelSwapButtonState();
}

class _ChannelSwapButtonState extends ConsumerState<ChannelSwapButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final swapped =
        ref.watch(audioProvider.select((state) => state.channelSwap));
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final tooltip = swapped ? '取消互换左右声道' : '互换左右声道';

    if (widget.pillStyle) {
      final bgColor = swapped
          ? scheme.primary.withValues(alpha: apple.isDark ? 0.18 : 0.12)
          : (_hovered ? apple.hoverFill : Colors.transparent);
      final borderColor = swapped
          ? scheme.primary.withValues(alpha: 0.48)
          : apple.hairline;
      final textColor = swapped ? scheme.primary : apple.textSecondary;

      return Tooltip(
        message: tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: GestureDetector(
            key: const Key('channel_swap_button'),
            behavior: HitTestBehavior.opaque,
            onTap: ref.read(audioProvider.notifier).toggleChannelSwap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutCubic,
              height: 26,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: borderColor, width: 0.8),
              ),
              alignment: Alignment.center,
              child: Text(
                'L⇄R',
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.0,
                  fontWeight: swapped ? FontWeight.w600 : FontWeight.w500,
                  color: textColor,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return IconButton(
      key: const Key('channel_swap_button'),
      tooltip: tooltip,
      onPressed: ref.read(audioProvider.notifier).toggleChannelSwap,
      iconSize: widget.iconSize,
      padding: widget.buttonSize < 48 ? EdgeInsets.zero : null,
      constraints: BoxConstraints.tightFor(
        width: widget.buttonSize,
        height: widget.buttonSize,
      ),
      color: swapped ? scheme.primary : apple.textSecondary,
      style: IconButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      icon: const Icon(Icons.swap_horiz_rounded),
    );
  }
}
