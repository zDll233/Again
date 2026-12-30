import 'package:again/services/audio/audio_notifier.dart';
import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProgressBar extends ConsumerStatefulWidget {
  const ProgressBar({
    super.key,
    this.trackAtTop = false,
    this.compact = false,
  });

  /// 窄屏进度条轨道位置: true 贴顶 (跑道胶囊/歌词控制区用), false 居中。
  final bool trackAtTop;

  /// 缩小触控盒高度, 用于桌面 Dock 内置或歌词页中紧贴时间文字的进度条。
  final bool compact;

  @override
  ConsumerState<ProgressBar> createState() => _ProgressBarState();
}

class _ProgressBarState extends ConsumerState<ProgressBar> {
  bool _hovered = false;
  bool _dragging = false;
  double? _dragProgress;

  double _progressValue(Duration position, Duration duration) {
    if (duration == Duration.zero || position == Duration.zero) return 0.0;
    return (position.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
  }

  /// 窄屏进度条: 纯轨道 (紧邻时间行), 点击/拖动 seek。
  /// 默认将轨道垂直居中于 40dp 触控盒内, 上下两侧保留对称热区便于手指命中。
  Widget _buildNarrow(
      BuildContext context, WidgetRef ref, AudioNotifier audioNotifier) {
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    return SizedBox(
      height: widget.compact ? 36 : 40,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final duration =
              ref.watch(audioProvider.select((state) => state.duration));
          final position =
              ref.watch(audioProvider.select((state) => state.position));
          final appearance = ref.watch(uiSettingsProvider).valueOrNull;
          final hasCustomThickness = appearance != null &&
              appearance.sliderThickness != UiSettings.defaultSliderThickness;
          final thickness =
              (hasCustomThickness ? appearance.sliderThickness : 4.0)
                  .clamp(2.0, 6.0);
          final progress = _dragging && _dragProgress != null
              ? _dragProgress!
              : _progressValue(position, duration);

          void seekAt(double dx) {
            if (duration == Duration.zero || constraints.maxWidth <= 0) return;
            final ratio = (dx / constraints.maxWidth).clamp(0.0, 1.0);
            setState(() => _dragProgress = ratio);
            audioNotifier.seek(Duration(
                milliseconds: (duration.inMilliseconds * ratio).round()));
          }

          final trackRadius = BorderRadius.circular(thickness / 2);
          final inactiveColor = apple.isDark
              ? Colors.white.withValues(alpha: 0.14)
              : Colors.black.withValues(alpha: 0.10);

          final track = SizedBox(
            width: constraints.maxWidth,
            height: thickness,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: inactiveColor,
                      borderRadius: trackRadius,
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: constraints.maxWidth * progress,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: trackRadius,
                    ),
                  ),
                ),
              ],
            ),
          );

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (d) => seekAt(d.localPosition.dx),
            onHorizontalDragStart: (d) {
              setState(() => _dragging = true);
              seekAt(d.localPosition.dx);
            },
            onHorizontalDragUpdate: (d) => seekAt(d.localPosition.dx),
            onHorizontalDragEnd: (_) => setState(() {
              _dragging = false;
              _dragProgress = null;
            }),
            onHorizontalDragCancel: () => setState(() {
              _dragging = false;
              _dragProgress = null;
            }),
            child: Align(
              alignment:
                  widget.trackAtTop ? Alignment.topCenter : Alignment.center,
              child: track,
            ),
          );
        },
      ),
    );
  }

  /// 桌面端进度条: 默认 3px 优雅细轨, 悬停/拖动平滑过渡至 5px 并浮现圆点,
  /// 支持点击、拖拽及鼠标滚轮微调 (±10s), 同时兼容 `uiSettingsProvider` 自定义。
  Widget _buildDesktop(
      BuildContext context, WidgetRef ref, AudioNotifier audioNotifier) {
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final duration = ref.watch(audioProvider.select((state) => state.duration));
    final position = ref.watch(audioProvider.select((state) => state.position));
    final appearance = ref.watch(uiSettingsProvider).valueOrNull;

    final alwaysShowThumb = appearance?.showSliderThumb ?? false;
    final hasCustomThickness = appearance != null &&
        appearance.sliderThickness != UiSettings.defaultSliderThickness;
    final restThickness =
        (hasCustomThickness ? appearance.sliderThickness : 3.0).clamp(1.5, 7.0);
    final activeThickness =
        (hasCustomThickness ? (restThickness + 2.0) : 5.0).clamp(3.0, 8.0);

    final isInteracting = _hovered || _dragging;
    final trackHeight = isInteracting ? activeThickness : restThickness;
    final showThumb = alwaysShowThumb || isInteracting;
    final thumbRadius = alwaysShowThumb
        ? (appearance?.sliderThumbSize ?? 5.0).clamp(3.5, 8.0)
        : 5.0;
    final progress = _dragging && _dragProgress != null
        ? _dragProgress!
        : _progressValue(position, duration);
    final inactiveColor = apple.isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.10);
    final thumbColor = apple.isDark ? Colors.white : scheme.primary;
    final hitHeight = widget.compact ? 20.0 : 28.0;

    return Listener(
      onPointerSignal: (pointerSignal) {
        if (pointerSignal is PointerScrollEvent && duration != Duration.zero) {
          final scrollDelta = pointerSignal.scrollDelta.dy;
          final step = scrollDelta > 0 ? -10000 : 10000;
          final nextMs = (ref.read(audioProvider).position.inMilliseconds + step)
              .clamp(0, duration.inMilliseconds);
          audioNotifier.seek(Duration(milliseconds: nextMs));
        }
      },
      child: MouseRegion(
        cursor: duration != Duration.zero
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: SizedBox(
          height: hitHeight,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final pad = thumbRadius;
              final usableWidth =
                  (constraints.maxWidth - pad * 2).clamp(0.0, double.infinity);

              void seekAt(double dx) {
                if (duration == Duration.zero || usableWidth <= 0) return;
                final ratio = ((dx - pad) / usableWidth).clamp(0.0, 1.0);
                setState(() => _dragProgress = ratio);
                audioNotifier.seek(Duration(
                    milliseconds: (duration.inMilliseconds * ratio).round()));
              }

              final activeWidth = usableWidth * progress;
              final thumbCenterX = pad + activeWidth;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) {
                  seekAt(d.localPosition.dx);
                  setState(() => _dragProgress = null);
                },
                onHorizontalDragStart: (d) {
                  setState(() => _dragging = true);
                  seekAt(d.localPosition.dx);
                },
                onHorizontalDragUpdate: (d) => seekAt(d.localPosition.dx),
                onHorizontalDragEnd: (_) => setState(() {
                  _dragging = false;
                  _dragProgress = null;
                }),
                onHorizontalDragCancel: () => setState(() {
                  _dragging = false;
                  _dragProgress = null;
                }),
                child: Stack(
                  alignment: Alignment.centerLeft,
                  clipBehavior: Clip.none,
                  children: [
                    // 轨道底槽 + 活跃进度条
                    Positioned(
                      left: pad,
                      right: pad,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        curve: Curves.easeOutCubic,
                        height: trackHeight,
                        decoration: BoxDecoration(
                          color: inactiveColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: progress,
                            heightFactor: 1.0,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: scheme.primary,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    // 悬停/拖动浮现的圆点滑块
                    Positioned(
                      left: thumbCenterX - thumbRadius,
                      child: IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: showThumb && duration != Duration.zero
                              ? 1.0
                              : 0.0,
                          duration: const Duration(milliseconds: 130),
                          child: AnimatedScale(
                            scale: showThumb ? 1.0 : 0.5,
                            duration: const Duration(milliseconds: 130),
                            curve: Curves.easeOutCubic,
                            child: Container(
                              width: thumbRadius * 2,
                              height: thumbRadius * 2,
                              decoration: BoxDecoration(
                                color: thumbColor,
                                shape: BoxShape.circle,
                                border: apple.isDark
                                    ? null
                                    : Border.all(
                                        color: Colors.white,
                                        width: 1.2,
                                      ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(
                                        alpha: apple.isDark ? 0.38 : 0.22),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final audioNotifier = ref.read(audioProvider.notifier);
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    if (isNarrow) {
      return _buildNarrow(context, ref, audioNotifier);
    }
    return _buildDesktop(context, ref, audioNotifier);
  }
}
