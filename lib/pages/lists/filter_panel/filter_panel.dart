import 'package:again/pages/lists/filter_panel/category_list.dart';
import 'package:again/pages/lists/filter_panel/cv_list.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// macOS 单列筛选侧边栏:
/// - 顶部轻头部: 「筛选」微标题 + 有筛选条件时浮现「重置」小胶囊
/// - 分区一: 分类 (紧凑垂直导航, 限高可滚)
/// - 极细分割线
/// - 分区二: 声优 (占剩余垂直空间, 单列完整展示名称 + 内联过滤)
class FilterPanel extends ConsumerWidget {
  const FilterPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    final isDark = apple.isDark;

    final hasActiveFilter = ref.watch(
          categoryProvider.select((state) =>
              state.cachedSelectedItem != null &&
              state.cachedSelectedItem != 'All'),
        ) ||
        ref.watch(cvProvider.select((state) =>
            state.cachedSelectedItem != null &&
            state.cachedSelectedItem != 'All'));

    final categoryCount =
        ref.watch(categoryProvider.select((state) => state.values.length));
    final listDensity =
        ref.watch(uiSettingsProvider).valueOrNull?.listDensity ?? 'comfortable';
    final itemExtent = listDensity == 'compact' ? 30.0 : 34.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 顶部轻头部
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 10, 6),
          child: Row(
            children: [
              Text(
                '筛选',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: apple.textSecondary,
                  letterSpacing: 0.3,
                ),
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 160),
                child: hasActiveFilter
                    ? InkWell(
                        key: const ValueKey('reset_filter_pill'),
                        onTap: ref.read(uiServiceProvider).onResetFilterPressed,
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.primary
                                .withValues(alpha: isDark ? 0.18 : 0.11),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '重置',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: scheme.primary,
                              height: 1.2,
                            ),
                          ),
                        ),
                      )
                    : const SizedBox(
                        key: ValueKey('reset_filter_empty'),
                        height: 22,
                      ),
              ),
            ],
          ),
        ),
        // 主分区内容
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              // 分类区最多占可用高度的 36% (上限 200px), 避免挤压声优列表
              final maxCategoryHeight =
                  (constraints.maxHeight * 0.36).clamp(72.0, 200.0);
              final desiredCategoryHeight = categoryCount == 0
                  ? 72.0
                  : (categoryCount * itemExtent + 6.0)
                      .clamp(40.0, maxCategoryHeight);

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                    child: Text(
                      '分类',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: apple.textTertiary,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  SizedBox(
                    height: desiredCategoryHeight,
                    child: const CategoryList(),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    child: Divider(
                      height: 0.5,
                      thickness: 0.5,
                      color: apple.hairline,
                    ),
                  ),
                  const Expanded(child: CvList()),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
