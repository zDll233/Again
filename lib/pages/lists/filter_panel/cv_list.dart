import 'package:again/pages/components/empty_state.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/text_settings.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:again/utils/kana_romaji.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

class CvList extends ConsumerStatefulWidget {
  const CvList({super.key});

  @override
  ConsumerState<CvList> createState() => _CvListState();
}

class _CvListState extends ConsumerState<CvList> {
  final TextEditingController _filterController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _filterController.dispose();
    super.dispose();
  }

  /// 过滤后保留原始 index, onSelected 需要原始 index。
  List<int> _filteredIndices(List<String> values) {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) {
      return List.generate(values.length, (i) => i);
    }
    final indices = <int>[];
    for (var i = 0; i < values.length; i++) {
      final cv = values[i];
      if (cv.toLowerCase().contains(q) ||
          kanaToRomaji(cv).toLowerCase().contains(q)) {
        indices.add(i);
      }
    }
    return indices;
  }

  @override
  Widget build(BuildContext context) {
    final values = ref.watch(cvProvider.select((state) => state.values));
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final bottomPad = isNarrow ? 96.0 : 12.0;

    // 实际声优数量 (不含首项 'All')
    final cvCount = values.isEmpty
        ? 0
        : (values.first == 'All' ? values.length - 1 : values.length);
    final filtered = _filteredIndices(values);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 声优分区标题 + 计数微标
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 12, 6),
          child: Row(
            children: [
              Text(
                '声优',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: apple.textTertiary,
                  letterSpacing: 0.2,
                ),
              ),
              const SizedBox(width: 6),
              if (cvCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: apple.hoverFill,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$cvCount',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: apple.textTertiary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
        ),
        // 紧凑内联声优过滤框
        if (values.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 6),
            child: Container(
              height: 28,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: apple.hoverFill,
                borderRadius: BorderRadius.circular(7),
                border: Border.all(
                  color: _query.isNotEmpty
                      ? scheme.primary.withValues(alpha: 0.40)
                      : apple.hairline,
                  width: 0.5,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.search_rounded,
                    size: 13.5,
                    color:
                        _query.isNotEmpty ? scheme.primary : apple.textTertiary,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: TextField(
                      controller: _filterController,
                      onChanged: (value) => setState(() => _query = value),
                      style: TextStyle(
                        fontSize: 12,
                        color: apple.textPrimary,
                        height: 1.2,
                      ),
                      cursorColor: scheme.primary,
                      cursorWidth: 1.3,
                      decoration: InputDecoration(
                        hintText: '筛选声优...',
                        hintStyle: TextStyle(
                          fontSize: 12,
                          color: apple.textTertiary,
                          height: 1.2,
                        ),
                        isCollapsed: true,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(vertical: 5),
                      ),
                    ),
                  ),
                  if (_query.isNotEmpty)
                    InkWell(
                      onTap: () {
                        _filterController.clear();
                        setState(() => _query = '');
                      },
                      borderRadius: BorderRadius.circular(999),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.close_rounded,
                          size: 12,
                          color: apple.textSecondary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        Expanded(
          child: values.isEmpty
              ? const EmptyState(
                  icon: Icons.person_search_rounded,
                  message: '暂无声优',
                )
              : filtered.isEmpty
                  ? const EmptyState(
                      icon: Icons.search_off_rounded,
                      message: '没有匹配的声优',
                    )
                  : ScrollablePositionedList.builder(
                      itemCount: filtered.length,
                      padding: EdgeInsets.only(top: 2, bottom: bottomPad),
                      itemBuilder: (context, index) => _CvSidebarItem(
                        label: values[filtered[index]],
                        originalIndex: filtered[index],
                      ),
                      itemScrollController:
                          ref.read(uiServiceProvider).cvScrollController,
                    ),
        ),
      ],
    );
  }
}

class _CvSidebarItem extends ConsumerWidget {
  const _CvSidebarItem({
    required this.label,
    required this.originalIndex,
  });

  final String label;
  final int originalIndex;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_cvSelectedProvider(originalIndex));
    final ts = ref.watch(textSettingsProvider).valueOrNull;
    final ui = ref.watch(uiSettingsProvider).valueOrNull;
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final isDark = apple.isDark;
    final isAll = label == 'All';
    final displayLabel = isAll ? '全部声优' : label;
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
          onTap: () => ref.read(cvProvider.notifier).onSelected(originalIndex),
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
                  isAll
                      ? Icons.people_alt_rounded
                      : (selected
                          ? Icons.person_rounded
                          : Icons.person_outline_rounded),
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

final _cvSelectedProvider =
    Provider.autoDispose.family<bool, int>((ref, index) {
  return index == ref.watch(cvProvider.select((state) => state.selectedIndex));
});
