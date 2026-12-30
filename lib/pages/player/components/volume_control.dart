import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 紧凑音量控制 (静音图标 + 悬停加粗横向音量条, 支持鼠标滚轮微调)。
/// 仅宽屏 (桌面) 使用 — 移动端移除应用内音量 (系统音量键更方便)。
class VolumeControl extends ConsumerStatefulWidget {
  const VolumeControl({
    super.key,
    this.maxSliderWidth = 84.0,
  });

  final double maxSliderWidth;

  @override
  ConsumerState<VolumeControl> createState() => _VolumeControlState();
}

class _VolumeControlState extends ConsumerState<VolumeControl> {
  bool _hovered = false;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    final audioNotifier = ref.read(audioProvider.notifier);
    final volume = ref.watch(audioProvider.select((state) => state.volume));
    final appearance = ref.watch(uiSettingsProvider).valueOrNull;
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;

    final alwaysShowThumb = appearance?.showSliderThumb ?? false;
    final hasCustomThickness = appearance != null &&
        appearance.sliderThickness != UiSettings.defaultSliderThickness;
    final restThickness =
        (hasCustomThickness ? appearance.sliderThickness : 3.0).clamp(1.5, 6.0);
    final activeThickness =
        (hasCustomThickness ? (restThickness + 2.0) : 5.0).clamp(3.0, 7.0);

    final isInteracting = _hovered || _dragging;
    final trackHeight = isInteracting ? activeThickness : restThickness;
    final showThumb = alwaysShowThumb || isInteracting;
    final thumbRadius = alwaysShowThumb
        ? (appearance?.sliderThumbSize ?? 4.5).clamp(3.5, 7.0)
        : 4.5;

    final IconData volumeIcon;
    if (volume <= 0.001) {
      volumeIcon = Icons.volume_off_rounded;
    } else if (volume < 0.5) {
      volumeIcon = Icons.volume_down_rounded;
    } else {
      volumeIcon = Icons.volume_up_rounded;
    }

    final inactiveColor = apple.isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.black.withValues(alpha: 0.10);
    final activeColor = isInteracting ? scheme.primary : apple.textSecondary;
    final thumbColor = apple.isDark ? Colors.white : scheme.primary;

    return Listener(
      onPointerSignal: (pointerSignal) {
        if (pointerSignal is PointerScrollEvent) {
          final scrollDelta = pointerSignal.scrollDelta.dy;
          final current = ref.read(audioProvider).volume;
          final step = scrollDelta > 0 ? -0.05 : 0.05;
          audioNotifier.setVolume((current + step).clamp(0.0, 1.0));
        }
      },
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: volume <= 0.001 ? '取消静音' : '静音',
            onPressed: audioNotifier.onMutePressed,
            iconSize: 18,
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            color: volume <= 0.001 ? apple.textTertiary : apple.textSecondary,
            icon: Icon(volumeIcon),
          ),
          const SizedBox(width: 2),
          Flexible(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minWidth: 24,
                maxWidth: widget.maxSliderWidth,
              ),
              child: MouseRegion(
                cursor: SystemMouseCursors.click,
                onEnter: (_) => setState(() => _hovered = true),
                onExit: (_) => setState(() => _hovered = false),
                child: SizedBox(
                  height: 28,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final pad = thumbRadius;
                      final usableWidth = (constraints.maxWidth - pad * 2)
                          .clamp(0.0, double.infinity);
                      final clampedVol = volume.clamp(0.0, 1.0);
                      final thumbCenterX = pad + usableWidth * clampedVol;

                      void updateAt(double dx) {
                        if (usableWidth <= 0) return;
                        final ratio =
                            ((dx - pad) / usableWidth).clamp(0.0, 1.0);
                        audioNotifier.setVolume(ratio);
                      }

                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) => updateAt(d.localPosition.dx),
                        onHorizontalDragStart: (d) {
                          setState(() => _dragging = true);
                          updateAt(d.localPosition.dx);
                        },
                        onHorizontalDragUpdate: (d) =>
                            updateAt(d.localPosition.dx),
                        onHorizontalDragEnd: (_) =>
                            setState(() => _dragging = false),
                        onHorizontalDragCancel: () =>
                            setState(() => _dragging = false),
                        child: Stack(
                          alignment: Alignment.centerLeft,
                          clipBehavior: Clip.none,
                          children: [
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
                                    widthFactor: clampedVol,
                                    heightFactor: 1.0,
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 140),
                                      decoration: BoxDecoration(
                                        color: activeColor,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              left: thumbCenterX - thumbRadius,
                              child: IgnorePointer(
                                child: AnimatedOpacity(
                                  opacity: showThumb ? 1.0 : 0.0,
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
                                                width: 1.0,
                                              ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: apple.isDark ? 0.36 : 0.20,
                                            ),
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
            ),
          ),
        ],
      ),
    );
  }
}
