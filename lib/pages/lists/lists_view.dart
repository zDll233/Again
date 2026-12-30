import 'dart:io';

import 'package:again/common/const.dart';
import 'package:again/pages/components/panel_switcher.dart';
import 'package:again/pages/lists/filter_panel/filter_panel.dart';
import 'package:again/pages/lists/tracks_panel/tracks_panel.dart';
import 'package:again/pages/lists/works_panel/works_panel.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 窄屏断点: 宽度不足以并排作品/音轨面板时改用左右滑动切换。
const double _narrowBreakpoint = 600;

/// 宽屏 macOS 单列侧边栏宽度。
const double _sidebarWidth = 236.0;

/// 窄屏筛选抽屉宽度 (占屏宽比例)。
const double _filterDrawerRatio = 0.76;

const bool _opaqueBackground = bool.fromEnvironment('OPAQUE_BG');

class ListsView extends ConsumerWidget {
  const ListsView({
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apple = context.appleColors;
    final windowEffect =
        ref.watch(windowEffectProvider).valueOrNull ?? WINDOW_EFFECT_ACRYLIC;
    final allowTranslucency = Platform.isWindows &&
        !_opaqueBackground &&
        windowEffect != WINDOW_EFFECT_OPAQUE;
    final sidebarBg = apple.sidebarBackgroundFor(
      windowEffect,
      allowTranslucency: allowTranslucency,
    );
    final canvasBg = apple.canvasBackgroundFor(
      windowEffect,
      allowTranslucency: allowTranslucency,
    );

    final filterExpanded = ref.watch(
      miscUIProvider.select((state) => state.filterExpanded),
    );
    final isNarrow = MediaQuery.sizeOf(context).width < _narrowBreakpoint;

    if (isNarrow) {
      final screenWidth = MediaQuery.sizeOf(context).width;
      final drawerWidth =
          (screenWidth * _filterDrawerRatio).clamp(248.0, 320.0).toDouble();
      final isDark = apple.isDark;
      return Stack(
        children: [
          ColoredBox(
            color: canvasBg,
            child: Column(
              children: [
                const _NarrowPageSegmentedBar(),
                Expanded(
                  child: PanelSwitcher(
                    panels: const [WorksPanel(), TracksPanel()],
                    pageProvider: listsPanelPageProvider,
                  ),
                ),
              ],
            ),
          ),
          // 筛选抽屉: 遮罩淡入, 面板从左侧滑入; 始终挂载才能完整播放收起动画。
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !filterExpanded,
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOut,
                opacity: filterExpanded ? 1.0 : 0.0,
                child: GestureDetector(
                  onTap: () =>
                      ref.read(miscUIProvider.notifier).toggleFilterExpanded(),
                  onHorizontalDragEnd: (details) {
                    if ((details.primaryVelocity ?? 0) < -120) {
                      ref.read(miscUIProvider.notifier).toggleFilterExpanded();
                    }
                  },
                  child: ColoredBox(
                    color: Colors.black.withValues(alpha: isDark ? 0.42 : 0.24),
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            width: drawerWidth,
            child: IgnorePointer(
              ignoring: !filterExpanded,
              child: ClipRect(
                child: AnimatedSlide(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  offset: filterExpanded ? Offset.zero : const Offset(-1, 0),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragEnd: (details) {
                      if ((details.primaryVelocity ?? 0) < -120) {
                        ref
                            .read(miscUIProvider.notifier)
                            .toggleFilterExpanded();
                      }
                    },
                    child: Material(
                      color: apple.sidebar,
                      elevation: 20,
                      shadowColor:
                          Colors.black.withValues(alpha: isDark ? 0.55 : 0.18),
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(18),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border(
                            right: BorderSide(
                              color: apple.hairline,
                              width: 0.5,
                            ),
                          ),
                        ),
                        child: const FilterPanel(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    // 宽屏: macOS 单列侧边栏 (236px) + 0.5px 细线 + 主内容区 (作品 | 0.5px | 音轨)
    return Row(
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: filterExpanded ? _sidebarWidth : 0,
          clipBehavior: Clip.hardEdge,
          decoration: const BoxDecoration(),
          child: filterExpanded
              ? OverflowBox(
                  minWidth: _sidebarWidth,
                  maxWidth: _sidebarWidth,
                  alignment: Alignment.centerRight,
                  child: ColoredBox(
                    color: sidebarBg,
                    child: const FilterPanel(),
                  ),
                )
              : null,
        ),
        if (filterExpanded) Container(width: 0.5, color: apple.hairline),
        Expanded(
          child: ColoredBox(
            color: canvasBg,
            child: Row(
              children: [
                const Flexible(flex: 16, child: WorksPanel()),
                Container(width: 0.5, color: apple.hairline),
                const Flexible(flex: 10, child: TracksPanel()),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// 窄屏顶部紧凑分段切换栏 (作品 / 音轨), 与 PanelSwitcher 左右滑动双向同步。
class _NarrowPageSegmentedBar extends ConsumerWidget {
  const _NarrowPageSegmentedBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(listsPanelPageProvider);
    final apple = context.appleColors;
    final isDark = apple.isDark;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 4),
      child: SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<int>(
          groupValue: page.clamp(0, 1),
          backgroundColor: apple.hoverFill,
          thumbColor: isDark ? apple.elevated : Colors.white,
          padding: const EdgeInsets.all(2.5),
          onValueChanged: (value) {
            if (value != null) {
              ref.read(listsPanelPageProvider.notifier).state = value;
            }
          },
          children: {
            0: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Text(
                '作品',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: page == 0 ? FontWeight.w600 : FontWeight.w500,
                  color: page == 0 ? apple.textPrimary : apple.textSecondary,
                ),
              ),
            ),
            1: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Text(
                '音轨',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: page == 1 ? FontWeight.w600 : FontWeight.w500,
                  color: page == 1 ? apple.textPrimary : apple.textSecondary,
                ),
              ),
            ),
          },
        ),
      ),
    );
  }
}
