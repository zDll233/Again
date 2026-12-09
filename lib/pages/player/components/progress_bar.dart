import 'package:again/pages/player/components/slider_thumb_shape.dart';
import 'package:again/services/audio/audio_notifier.dart';
import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProgressBar extends ConsumerWidget {
  const ProgressBar({
    super.key,
    this.trackAtTop = false,
    this.compact = false,
  });

  /// 窄屏进度条轨道位置: true 贴顶 (跑道胶囊/歌词控制区用), false 贴底。
  final bool trackAtTop;

  /// 缩小窄屏触控盒高度, 用于歌词页中紧贴时间文字的进度条。
  final bool compact;

  /// 窄屏进度条: 纯轨道 (紧邻时间行), 点击/拖动 seek。
  /// 默认将轨道垂直居中于 40dp 触控盒内, 上下两侧保留对称热区便于手指命中。
  Widget _buildNarrow(
      BuildContext context, WidgetRef ref, AudioNotifier audioNotifier) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: compact ? 36 : 40,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final duration =
              ref.watch(audioProvider.select((state) => state.duration));
          final position =
              ref.watch(audioProvider.select((state) => state.position));
          final appearance = ref.watch(uiSettingsProvider).valueOrNull;
          final thickness =
              (appearance?.sliderThickness ?? UiSettings.defaultSliderThickness)
                  .clamp(1.0, 6.0);
          final progress =
              (duration == Duration.zero || position == Duration.zero)
                  ? 0.0
                  : (position.inMilliseconds / duration.inMilliseconds)
                      .clamp(0.0, 1.0);

          void seekAt(double dx) {
            if (duration == Duration.zero) return;
            final ratio = (dx / constraints.maxWidth).clamp(0.0, 1.0);
            audioNotifier.seek(Duration(
                milliseconds: (duration.inMilliseconds * ratio).round()));
          }

          final trackRadius = BorderRadius.circular(thickness / 2);
          final track = SizedBox(
            width: constraints.maxWidth,
            height: thickness,
            child: Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: 0.12),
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
            onHorizontalDragStart: (d) => seekAt(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => seekAt(d.localPosition.dx),
            child: Align(
              alignment:
                  trackAtTop ? Alignment.topCenter : Alignment.center,
              child: track,
            ),
          );
        },
      ),
    );
  }

  double _getProgressBarValue(Duration position, Duration duration) {
    if (position != Duration.zero &&
        duration != Duration.zero &&
        position.inMilliseconds > 0 &&
        position.inMilliseconds < duration.inMilliseconds) {
      return position.inMilliseconds / duration.inMilliseconds;
    } else {
      return 0.0;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final audioNotifier = ref.read(audioProvider.notifier);
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    if (isNarrow) {
      return _buildNarrow(context, ref, audioNotifier);
    }
    final appWidth = MediaQuery.of(context).size.width;
    return Listener(
      onPointerSignal: (pointerSignal) {
        if (pointerSignal is PointerScrollEvent) {
          final scrollDelta = pointerSignal.scrollDelta.dy;
          int step = 10000;
          if (scrollDelta > 0) {
            step = -step;
          }
          audioNotifier.seek(Duration(
              milliseconds:
                  ref.read(audioProvider).position.inMilliseconds + step));
        }
      },
      child: SizedBox(
        height: 40,
        width: appWidth,
        child: Consumer(
          builder: (_, WidgetRef ref, __) {
            final duration =
                ref.watch(audioProvider.select((state) => state.duration));
            final position =
                ref.watch(audioProvider.select((state) => state.position));
            // 是否显示滑块圆点 / 轨道粗细 (设置项)
            final appearance = ref.watch(uiSettingsProvider).valueOrNull;
            final showThumb = appearance?.showSliderThumb ?? false;
            final thickness = appearance?.sliderThickness ??
                UiSettings.defaultSliderThickness;
            final thumbSize = appearance?.sliderThumbSize ?? 5;

            return SliderTheme(
              data: SliderTheme.of(context).copyWith(
                thumbShape: showThumb
                    ? RoundSliderThumbShape(enabledThumbRadius: thumbSize)
                    : const NoThumbShape(),
                overlayShape: showThumb
                    ? RoundSliderOverlayShape(overlayRadius: thumbSize + 6)
                    : const NoThumbShape(),
                trackHeight: thickness,
              ),
              child: Slider(
                focusNode: FocusNode(canRequestFocus: false),
                onChanged: (value) {
                  if (duration != Duration.zero) {
                    final position = value * duration.inMilliseconds;
                    audioNotifier
                        .seek(Duration(milliseconds: position.round()));
                  }
                },
                value: _getProgressBarValue(position, duration),
              ),
            );
          },
        ),
      ),
    );
  }
}
