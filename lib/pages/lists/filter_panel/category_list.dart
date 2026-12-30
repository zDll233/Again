import 'package:again/pages/components/empty_state.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/text_settings.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

class CategoryList extends ConsumerWidget {
  const CategoryList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final values = ref.watch(categoryProvider.select((state) => state.values));
    if (values.isEmpty) {
      return const EmptyState(
        icon: Icons.folder_open_rounded,
        message: '暂无分类',
      );
    }

    return ScrollablePositionedList.builder(
      itemCount: values.length,
      padding: const EdgeInsets.symmetric(vertical: 2),
      itemBuilder: (context, index) => _CategorySidebarItem(
        label: values[index],
        index: index,
      ),
      itemScrollController: ref.read(uiServiceProvider).cateScrollController,
    );
  }
}

class _CategorySidebarItem extends ConsumerWidget {
  const _CategorySidebarItem({
    required this.label,
    required this.index,
  });

  final String label;
  final int index;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_categorySelectedProvider(index));
    final ts = ref.watch(textSettingsProvider).valueOrNull;
    final ui = ref.watch(uiSettingsProvider).valueOrNull;
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final isDark = apple.isDark;
    final isAll = label == 'All';
    final displayLabel = isAll ? '全部' : label;
    final compact = ui?.listDensity == 'compact';

    final themeHue = resolveThemeHueSource(scheme, kDefaultThemeSeed);
    final customColor =
        ts?.panelTextColor?.resolve(apple.textPrimary, themeHue);
    final textColor = selected
        ? scheme.primary
        : (customColor ?? apple.textPrimary);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: isDark ? 0.16 : 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: () => ref.read(categoryProvider.notifier).onSelected(index),
          borderRadius: BorderRadius.circular(8),
          hoverColor: selected
              ? scheme.primary.withValues(alpha: isDark ? 0.20 : 0.13)
              : apple.hoverFill,
          highlightColor: apple.selectedFill,
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 10,
              vertical: compact ? 5.0 : 7.0,
            ),
            child: Row(
              children: [
                Icon(
                  isAll ? Icons.apps_rounded : Icons.folder_rounded,
                  size: 15,
                  color: selected ? scheme.primary : apple.textSecondary,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    displayLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: ts?.panelTextSize != null
                          ? ts!.panelTextSize.clamp(11.5, 16.0)
                          : 13.0,
                      fontWeight: selected
                          ? FontWeight.w600
                          : (ts != null
                              ? fontWeightFor(ts.panelTextWeight)
                              : FontWeight.w400),
                      color: textColor,
                      height: 1.2,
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
}

final _categorySelectedProvider =
    Provider.autoDispose.family<bool, int>((ref, index) {
  return index ==
      ref.watch(categoryProvider.select((state) => state.selectedIndex));
});
