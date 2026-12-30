import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 折叠/展开侧边栏筛选面板的按钮; 面板展开或已有生效筛选条件时高亮。
/// 侧边栏收起但存在生效筛选条件时, 附带精致小圆点提示。
/// 歌词界面没有筛选面板, 隐藏该按钮。
class FilterToggleBtn extends ConsumerWidget {
  const FilterToggleBtn({
    super.key,
    this.buttonWidth = 34.0,
    this.buttonHeight = 34.0,
  });

  final double buttonWidth;
  final double buttonHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expanded = ref.watch(
      miscUIProvider.select((state) => state.filterExpanded),
    );
    // 歌词界面: 宽屏标题栏仍在, 但此时没有筛选面板可开关, 隐藏按钮
    final showLyricPanel = ref.watch(
      miscUIProvider.select((state) => state.showLyricPanel),
    );
    if (showLyricPanel) return const SizedBox.shrink();

    final hasActiveFilter = ref.watch(
          categoryProvider.select((state) =>
              state.cachedSelectedItem != null &&
              state.cachedSelectedItem != 'All'),
        ) ||
        ref.watch(cvProvider.select((state) =>
            state.cachedSelectedItem != null &&
            state.cachedSelectedItem != 'All'));

    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final isHighlighted = expanded || hasActiveFilter;
    final showFilterDot = !expanded && hasActiveFilter;

    return IconButton(
      onPressed: () =>
          ref.read(miscUIProvider.notifier).toggleFilterExpanded(),
      style: IconButton.styleFrom(
        backgroundColor: expanded ? apple.hoverFill : Colors.transparent,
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
      tooltip: expanded ? '收起侧边栏' : '展开侧边栏',
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          Icon(
            isHighlighted
                ? Icons.view_sidebar_rounded
                : Icons.view_sidebar_outlined,
            color: isHighlighted ? scheme.primary : apple.textSecondary,
          ),
          if (showFilterDot)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                key: const Key('filter_active_dot'),
                width: 6,
                height: 6,
                decoration: BoxDecoration(
                  color: scheme.primary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
