import 'package:again/pages/lists/works_panel/works_list.dart';
import 'package:again/services/ui/presentation/filter/sort_oder/sort_order_state.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class WorksPanel extends ConsumerWidget {
  const WorksPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final values = ref.watch(voiceWorkProvider.select((state) => state.values));
    final globalQuery = ref.watch(globalSearchQueryProvider).trim();
    final matchedCount = globalQuery.isEmpty
        ? values.length
        : values.where((v) => voiceWorkMatchesQuery(v, globalQuery)).length;

    final sortOrder = ref.watch(
          sortOrderProvider.select((state) => state.cachedSelectedItem),
        ) ??
        SortOrder.byTitleAsc;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 极简苹果式页头: 大号清晰标题 + 等宽数量胶囊 + 紧凑排序菜单
        Padding(
          padding: EdgeInsets.fromLTRB(
            isNarrow ? 14 : 18,
            isNarrow ? 8 : 12,
            isNarrow ? 10 : 14,
            isNarrow ? 6 : 8,
          ),
          child: Row(
            children: [
              Text(
                '作品',
                style: TextStyle(
                  fontSize: isNarrow ? 17 : 18,
                  fontWeight: FontWeight.w700,
                  color: apple.textPrimary,
                  letterSpacing: -0.3,
                  height: 1.2,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: globalQuery.isNotEmpty
                      ? scheme.primary.withValues(
                          alpha: apple.isDark ? 0.18 : 0.11,
                        )
                      : apple.hoverFill,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  globalQuery.isNotEmpty
                      ? '$matchedCount / ${values.length}'
                      : '${values.length}',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: globalQuery.isNotEmpty
                        ? scheme.primary
                        : apple.textSecondary,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.2,
                  ),
                ),
              ),
              const Spacer(),
              PopupMenuButton<SortOrder>(
                tooltip: '排序方式',
                initialValue: sortOrder,
                onSelected: (value) =>
                    ref.read(sortOrderProvider.notifier).setSortOrder(value),
                itemBuilder: (context) {
                  return [
                    for (final s in SortOrder.values)
                      PopupMenuItem<SortOrder>(
                        value: s,
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(
                              width: 16,
                              child: s == sortOrder
                                  ? Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: scheme.primary,
                                    )
                                  : null,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              s.label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: s == sortOrder
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: s == sortOrder
                                    ? scheme.primary
                                    : apple.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ];
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: apple.hoverFill,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: apple.hairline, width: 0.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.swap_vert_rounded,
                        size: 15,
                        color: apple.textSecondary,
                      ),
                      if (!isNarrow) ...[
                        const SizedBox(width: 4),
                        Text(
                          sortOrder.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: apple.textSecondary,
                            height: 1.2,
                          ),
                        ),
                      ],
                      const SizedBox(width: 2),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 15,
                        color: apple.textTertiary,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const Expanded(child: WorksListView()),
      ],
    );
  }
}
