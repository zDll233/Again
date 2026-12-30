import 'package:again/models/voice_item.dart';
import 'package:again/pages/components/empty_state.dart';
import 'package:again/pages/components/searchable_header.dart';
import 'package:again/pages/lists/works_panel/works_list.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/text_settings.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:again/utils/kana_romaji.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

/// 判断单条音轨是否匹配搜索关键词 (支持标题与假名罗马音)。
bool voiceItemMatchesQuery(VoiceItem item, String rawQuery) {
  final trimmed = rawQuery.trim().toLowerCase();
  if (trimmed.isEmpty) return true;
  final titleLower = item.title.toLowerCase();
  final romajiLower = kanaToRomaji(item.title).toLowerCase();
  final tokens = trimmed.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
  for (final token in tokens) {
    if (!titleLower.contains(token) && !romajiLower.contains(token)) {
      return false;
    }
  }
  return true;
}

class TracksListView extends ConsumerStatefulWidget {
  const TracksListView({super.key});

  @override
  ConsumerState<TracksListView> createState() => _TracksListViewState();
}

class _TracksListViewState extends ConsumerState<TracksListView> {
  String _localQuery = '';

  /// 过滤后保留原始 index, onSelected 需要原始 index。
  List<int> _filteredIndices(
    List<VoiceItem> values, {
    required String effectiveGlobalQuery,
    required bool localSearchEnabled,
  }) {
    final gq = effectiveGlobalQuery.trim();
    final lq = localSearchEnabled ? _localQuery.trim() : '';
    if (gq.isEmpty && lq.isEmpty) {
      return List.generate(values.length, (i) => i);
    }
    final indices = <int>[];
    for (var i = 0; i < values.length; i++) {
      final item = values[i];
      if (gq.isNotEmpty && !voiceItemMatchesQuery(item, gq)) continue;
      if (lq.isNotEmpty && !voiceItemMatchesQuery(item, lq)) continue;
      indices.add(i);
    }
    return indices;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final uiService = ref.read(uiServiceProvider);
      uiService.scrollToIndex(
        uiService.tracksScrollController,
        ref.read(voiceItemProvider).selectedIndex,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final values = ref.watch(voiceItemProvider.select((state) => state.values));
    final selectedWork = ref.watch(
      voiceWorkProvider.select((state) => state.cachedSelectedItem),
    );
    if (values.isEmpty) {
      return EmptyState(
        icon: Icons.queue_music_rounded,
        message: selectedWork == null ? '从左侧选择一个作品' : '暂无音轨',
      );
    }

    final globalQuery = ref.watch(globalSearchQueryProvider).trim();
    // 若当前选中作品本身已命中全局搜索词 (如按 RJ 号/声优搜到作品并点开),
    // 则完整展示其音轨, 避免搜作品后音轨变空; 反之则按全局词即时过滤音轨。
    final applyGlobalFilter = globalQuery.isNotEmpty &&
        (selectedWork == null ||
            !voiceWorkMatchesQuery(selectedWork, globalQuery));
    final localSearchEnabled = searchEnabledFor(ref, searchTracksEnabledProvider);

    final filtered = _filteredIndices(
      values,
      effectiveGlobalQuery: applyGlobalFilter ? globalQuery : '',
      localSearchEnabled: localSearchEnabled,
    );

    final Widget listBody = filtered.isEmpty
        ? const EmptyState(
            icon: Icons.search_off_rounded,
            message: '没有匹配的音轨',
          )
        : _buildList(values, filtered);

    if (!localSearchEnabled) {
      return listBody;
    }

    return Column(
      children: [
        SearchableHeader(
          title: '音轨',
          query: _localQuery,
          onQueryChanged: (value) => setState(() => _localQuery = value),
          onClear: () => setState(() => _localQuery = ''),
          compact: true,
        ),
        Expanded(child: listBody),
      ],
    );
  }

  /// 精致序号音轨表。
  Widget _buildList(List<VoiceItem> values, List<int> indices) {
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final bottomPad = isNarrow ? 120.0 : 16.0;
    return ScrollablePositionedList.builder(
      itemCount: indices.length,
      padding: EdgeInsets.only(top: 4, bottom: bottomPad),
      itemScrollController: ref.read(uiServiceProvider).tracksScrollController,
      itemBuilder: (context, idx) {
        final originalIndex = indices[idx];
        final isLast = idx == indices.length - 1;
        return _TrackRow(
          voiceItem: values[originalIndex],
          originalIndex: originalIndex,
          isLast: isLast,
        );
      },
    );
  }
}

class _TrackRow extends ConsumerWidget {
  const _TrackRow({
    required this.voiceItem,
    required this.originalIndex,
    required this.isLast,
  });

  final VoiceItem voiceItem;
  final int originalIndex;
  final bool isLast;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCurrentTrack = ref.watch(_voiceItemSelectedProvider(originalIndex));
    final ts = ref.watch(textSettingsProvider).valueOrNull;
    final ui = ref.watch(uiSettingsProvider).valueOrNull;
    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final isDark = apple.isDark;
    final compact = ui?.listDensity == 'compact';

    final themeHue = resolveThemeHueSource(scheme, kDefaultThemeSeed);
    final customColor =
        ts?.panelTextColor?.resolve(apple.textPrimary, themeHue);
    final trackNo = (originalIndex + 1).toString().padLeft(2, '0');

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
          child: Material(
            color: isCurrentTrack
                ? scheme.primary.withValues(alpha: isDark ? 0.14 : 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            child: InkWell(
              onTap: () => ref
                  .read(voiceItemProvider.notifier)
                  .onSelected(originalIndex),
              borderRadius: BorderRadius.circular(8),
              hoverColor: isCurrentTrack
                  ? scheme.primary.withValues(alpha: isDark ? 0.18 : 0.12)
                  : apple.hoverFill,
              highlightColor: apple.selectedFill,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: compact ? 7.0 : 10.0,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 26,
                      child: Center(
                        child: isCurrentTrack
                            ? Icon(
                                Icons.graphic_eq_rounded,
                                size: 16,
                                color: scheme.primary,
                              )
                            : Text(
                                trackNo,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: apple.textTertiary,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        voiceItem.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: ts?.panelTextSize ?? 13.5,
                          fontWeight: isCurrentTrack
                              ? FontWeight.w600
                              : (ts != null
                                  ? fontWeightFor(ts.panelTextWeight)
                                  : FontWeight.w400),
                          color: isCurrentTrack
                              ? scheme.primary
                              : (customColor ?? apple.textPrimary),
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (!isLast)
          Padding(
            padding: const EdgeInsets.only(left: 52, right: 16),
            child: Divider(
              height: 0.5,
              thickness: 0.5,
              color: apple.hairline,
            ),
          ),
      ],
    );
  }
}

final _voiceItemSelectedProvider =
    Provider.autoDispose.family<bool, int>((ref, index) {
  final voiceWorkPlaying = ref.watch(isSelectedVoiceWorkPlaying);
  return index ==
          ref.watch(voiceItemProvider.select((state) => state.selectedIndex)) &&
      voiceWorkPlaying;
});
