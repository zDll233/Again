import 'dart:async';

import 'package:again/common/const.dart';
import 'package:again/models/voice_work.dart';
import 'package:again/pages/components/empty_state.dart';
import 'package:again/pages/components/image_thumbnail.dart';
import 'package:again/pages/components/searchable_header.dart';
import 'package:again/pages/lists/works_panel/vw_menu_btn.dart';
import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/database/voice_updater.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/text_settings.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:again/services/ui/ui_service.dart';
import 'package:again/utils/kana_romaji.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

/// 判断作品是否匹配搜索关键词 (支持标题、假名罗马音、RJ/VJ/BJ 编号、声优名,
/// 支持空格分隔多词同时匹配)。
bool voiceWorkMatchesQuery(VoiceWork work, String rawQuery) {
  final trimmed = rawQuery.trim().toLowerCase();
  if (trimmed.isEmpty) return true;
  final tokens = trimmed.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
  final titleLower = work.title.toLowerCase();
  final sourceIdLower = work.sourceId.toLowerCase();
  final romajiLower = kanaToRomaji(work.title).toLowerCase();
  final cvs = work.title.contains('-')
      ? getCvList(work.title).map((c) => c.toLowerCase()).toList()
      : const <String>[];

  for (final token in tokens) {
    final hit = titleLower.contains(token) ||
        sourceIdLower.contains(token) ||
        romajiLower.contains(token) ||
        cvs.any(
          (cv) => cv.contains(token) || kanaToRomaji(cv).toLowerCase().contains(token),
        );
    if (!hit) return false;
  }
  return true;
}

/// 从作品标题提取首个声优名 (约定格式: `cv1&cv2-title`)。
String _primaryCvLabel(VoiceWork work) {
  if (!work.title.contains('-')) return '';
  final cvs = getCvList(work.title).where((c) => c.trim().isNotEmpty).toList();
  if (cvs.isEmpty) return '';
  return cvs.length == 1 ? cvs.first : '${cvs.first} 等';
}

class WorksListView extends ConsumerStatefulWidget {
  const WorksListView({super.key});

  @override
  ConsumerState<WorksListView> createState() => _WorksListViewState();
}

class _WorksListViewState extends ConsumerState<WorksListView> {
  /// 宽屏左右拖拽开关筛选面板的最小横向位移 (逻辑像素)。
  static const _filterDragThreshold = 48.0;

  final ScrollController _gridScrollController = ScrollController();
  late final UIService _uiService;

  String _localQuery = '';
  Offset? _panelSwipeStart;
  Offset? _panelSwipeEnd;

  // 网格定位计算缓存 (由 LayoutBuilder 实时更新)
  int _gridCrossAxisCount = 2;
  double _gridMainAxisExtent = 220.0;
  double _gridMainAxisSpacing = 16.0;
  double _gridTopPadding = 8.0;
  List<int> _lastFilteredIndices = const [];

  @override
  void initState() {
    super.initState();
    _uiService = ref.read(uiServiceProvider);
    _uiService.worksGridScrollToIndex = _scrollGridToIndex;
  }

  @override
  void dispose() {
    if (_uiService.worksGridScrollToIndex == _scrollGridToIndex) {
      _uiService.worksGridScrollToIndex = null;
    }
    _gridScrollController.dispose();
    super.dispose();
  }

  void _scrollGridToIndex(int originalIndex) {
    if (!_gridScrollController.hasClients) return;
    final visiblePos = _lastFilteredIndices.indexOf(originalIndex);
    if (visiblePos < 0) return;
    final row = visiblePos ~/ _gridCrossAxisCount.clamp(1, 100);
    final rawOffset =
        _gridTopPadding + row * (_gridMainAxisExtent + _gridMainAxisSpacing);
    final maxScroll = _gridScrollController.position.maxScrollExtent;
    _gridScrollController.animateTo(
      rawOffset.clamp(0.0, maxScroll),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  /// 结合全局搜索词与面板内搜索词, 保留原始索引以供 onSelected 使用。
  List<int> _filteredIndices(
    List<VoiceWork> values,
    String globalQuery,
    bool localSearchEnabled,
  ) {
    final gq = globalQuery.trim();
    final lq = localSearchEnabled ? _localQuery.trim() : '';
    if (gq.isEmpty && lq.isEmpty) {
      return List.generate(values.length, (i) => i);
    }
    final indices = <int>[];
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      if (gq.isNotEmpty && !voiceWorkMatchesQuery(v, gq)) continue;
      if (lq.isNotEmpty && !voiceWorkMatchesQuery(v, lq)) continue;
      indices.add(i);
    }
    return indices;
  }

  Widget _withPanelSwipe(Widget child) {
    // 窄屏 (移动端): 右划开筛选抽屉, 左划切到音轨面板。
    // 宽屏 (桌面): 音轨面板已并排显示, 左右拖拽只用来开关筛选面板 ——
    // 筛选面板从左侧展开, 所以右拖展开、左拖收起。
    final isWide = MediaQuery.sizeOf(context).width >= 600;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (details) {
        _panelSwipeStart = details.globalPosition;
        _panelSwipeEnd = details.globalPosition;
      },
      onHorizontalDragUpdate: (details) {
        _panelSwipeEnd = details.globalPosition;
      },
      onHorizontalDragEnd: (_) => _onPanelSwipeEnd(isWide),
      child: child,
    );
  }

  /// 拖拽结束: 按「起点 → 终点」的真实位移判断方向。
  void _onPanelSwipeEnd(bool isWide) {
    final start = _panelSwipeStart;
    final end = _panelSwipeEnd;
    _panelSwipeStart = null;
    _panelSwipeEnd = null;
    if (start == null || end == null) return;
    final delta = end - start;
    if (delta.dx.abs() <= delta.dy.abs() * 1.3) return;
    if (isWide) {
      if (delta.dx.abs() < _filterDragThreshold) return;
      ref.read(miscUIProvider.notifier).setFilterExpanded(delta.dx > 0);
      return;
    }
    if (delta.dx > 0) {
      ref.read(miscUIProvider.notifier).toggleFilterExpanded();
    } else {
      ref.read(listsPanelPageProvider.notifier).state = 1;
    }
  }

  Future<void> _selectWork(int originalIndex, {required bool isNarrow}) async {
    await ref.read(voiceWorkProvider.notifier).onSelected(originalIndex);
    if (isNarrow && mounted) {
      ref.read(listsPanelPageProvider.notifier).state = 1;
    }
  }

  Future<void> _playWork(int originalIndex, VoiceWork work) async {
    final isPlayingThisWork = ref.read(isSelectedFilterPlaying) &&
        ref.read(voiceWorkProvider).playingIndex == originalIndex;
    if (isPlayingThisWork) {
      ref.read(audioProvider.notifier).switchPauseResume();
      return;
    }
    await ref.read(voiceWorkProvider.notifier).onSelected(originalIndex);
    if (!mounted) return;
    final tracks = ref.read(voiceItemProvider).values;
    if (tracks.isNotEmpty) {
      await ref.read(voiceItemProvider.notifier).onSelected(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final values = ref.watch(voiceWorkProvider.select((state) => state.values));
    final viewMode = ref.watch(worksViewModeProvider);
    final globalQuery = ref.watch(globalSearchQueryProvider);
    final localSearchEnabled = searchEnabledFor(ref, searchWorksEnabledProvider);
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    if (values.isEmpty) {
      return _withPanelSwipe(
        const EmptyState(
          icon: Icons.library_music_rounded,
          message: '暂无作品',
        ),
      );
    }

    final filtered = _filteredIndices(values, globalQuery, localSearchEnabled);
    _lastFilteredIndices = filtered;

    final Widget body;
    if (filtered.isEmpty) {
      body = _withPanelSwipe(
        const EmptyState(
          icon: Icons.search_off_rounded,
          message: '没有匹配的作品',
        ),
      );
    } else if (viewMode == kWorksViewList) {
      body = _withPanelSwipe(_buildListView(values, filtered, isNarrow));
    } else {
      body = _withPanelSwipe(_buildGridView(values, filtered, isNarrow));
    }

    if (!localSearchEnabled) {
      return body;
    }

    // 兼容旧版面板内搜索头部: 拖拽层只包列表本体, 不包搜索框
    return Column(
      children: [
        SearchableHeader(
          title: '作品',
          query: _localQuery,
          onQueryChanged: (value) => setState(() => _localQuery = value),
          onClear: () => setState(() => _localQuery = ''),
          compact: true,
        ),
        Expanded(child: body),
      ],
    );
  }

  /// 封面网格视图 (默认): 1:1 大圆角封面 + 悬停播放/菜单浮层 + 紧凑两行排版。
  Widget _buildGridView(
    List<VoiceWork> values,
    List<int> filtered,
    bool isNarrow,
  ) {
    final bottomPad = isNarrow ? 120.0 : 20.0;
    final hPad = isNarrow ? 14.0 : 18.0;
    final crossSpacing = isNarrow ? 12.0 : 16.0;
    final mainSpacing = isNarrow ? 14.0 : 18.0;
    const topPad = 6.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availWidth = (constraints.maxWidth - hPad * 2).clamp(120.0, 4000.0);
        final crossAxisCount = isNarrow
            ? 2
            : ((availWidth + crossSpacing) / (185.0 + crossSpacing))
                .ceil()
                .clamp(2, 10);
        final tileWidth =
            (availWidth - crossSpacing * (crossAxisCount - 1)) / crossAxisCount;
        // 1:1 封面 + 8px 间距 + 标题两行 (~36px) + 元数据一行 (~18px) + 缓冲
        final mainAxisExtent = tileWidth + 66.0;

        _gridCrossAxisCount = crossAxisCount;
        _gridMainAxisExtent = mainAxisExtent;
        _gridMainAxisSpacing = mainSpacing;
        _gridTopPadding = topPad;

        return GridView.builder(
          controller: _gridScrollController,
          padding: EdgeInsets.fromLTRB(hPad, topPad, hPad, bottomPad),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: crossSpacing,
            mainAxisSpacing: mainSpacing,
            mainAxisExtent: mainAxisExtent,
          ),
          itemCount: filtered.length,
          itemBuilder: (context, idx) {
            final originalIndex = filtered[idx];
            return _WorkGridCard(
              voiceWork: values[originalIndex],
              originalIndex: originalIndex,
              isNarrow: isNarrow,
              onTap: () => _selectWork(originalIndex, isNarrow: isNarrow),
              onPlayTap: () => _playWork(originalIndex, values[originalIndex]),
            );
          },
        );
      },
    );
  }

  /// 精简列表视图: 56×56 圆角封面 + 两行标题 + RJ/CV 元数据 + 柔和悬停底色。
  Widget _buildListView(
    List<VoiceWork> values,
    List<int> filtered,
    bool isNarrow,
  ) {
    final bottomPad = isNarrow ? 120.0 : 16.0;
    return ScrollablePositionedList.builder(
      itemCount: filtered.length,
      padding: EdgeInsets.fromLTRB(8, 2, 8, bottomPad),
      itemScrollController: ref.read(uiServiceProvider).worksScrollController,
      itemBuilder: (context, idx) {
        final originalIndex = filtered[idx];
        return _WorkListRow(
          voiceWork: values[originalIndex],
          originalIndex: originalIndex,
          onTap: () => _selectWork(originalIndex, isNarrow: isNarrow),
        );
      },
    );
  }
}

/// 封面网格单个作品卡片。
class _WorkGridCard extends ConsumerStatefulWidget {
  const _WorkGridCard({
    required this.voiceWork,
    required this.originalIndex,
    required this.isNarrow,
    required this.onTap,
    required this.onPlayTap,
  });

  final VoiceWork voiceWork;
  final int originalIndex;
  final bool isNarrow;
  final VoidCallback onTap;
  final VoidCallback onPlayTap;

  @override
  ConsumerState<_WorkGridCard> createState() => _WorkGridCardState();
}

class _WorkGridCardState extends ConsumerState<_WorkGridCard> {
  bool _hovered = false;
  bool _menuOpen = false;

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(_voiceWorkSelectedProvider(widget.originalIndex));
    final isThisWorkPlaying =
        ref.watch(_voiceWorkPlayingProvider(widget.originalIndex));
    final isAudioPlaying =
        ref.watch(audioProvider.select((s) => s.isPlaying));
    final ts = ref.watch(textSettingsProvider).valueOrNull;

    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final isDark = apple.isDark;
    final themeHue = resolveThemeHueSource(scheme, kDefaultThemeSeed);
    final customTitleColor =
        ts?.panelTextColor?.resolve(apple.textPrimary, themeHue);

    final cvLabel = _primaryCvLabel(widget.voiceWork);
    final hasSourceId = widget.voiceWork.sourceId.isNotEmpty;
    final showOverlay = _hovered || _menuOpen;
    final showOverlayControls = showOverlay || widget.isNarrow;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1:1 圆角封面 + 悬停微缩放 + 选中强调边框 + 浮层播放/菜单按钮
            AspectRatio(
              aspectRatio: 1.0,
              child: AnimatedScale(
                scale: showOverlay ? 1.02 : 1.0,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: selected
                        ? Border.all(
                            color: scheme.primary.withValues(alpha: 0.90),
                            width: 2.0,
                          )
                        : Border.all(color: apple.hairline, width: 0.5),
                    boxShadow: [
                      BoxShadow(
                        color: selected
                            ? scheme.primary
                                .withValues(alpha: isDark ? 0.28 : 0.20)
                            : Colors.black.withValues(
                                alpha: showOverlay
                                    ? (isDark ? 0.42 : 0.16)
                                    : (isDark ? 0.28 : 0.09),
                              ),
                        blurRadius: showOverlay || selected ? 16 : 8,
                        offset: Offset(0, showOverlay ? 6 : 3),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(selected ? 10 : 12),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        ImageThumbnail(
                          imagePath: widget.voiceWork.coverPath,
                          borderRadius: selected ? 10 : 12,
                          showShadow: false,
                          enablePreviewOnTap: false,
                          fillParent: true,
                        ),
                        // 正在播放徽标 (左上角)
                        if (isThisWorkPlaying)
                          Positioned(
                            left: 8,
                            top: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: scheme.primary.withValues(alpha: 0.92),
                                borderRadius: BorderRadius.circular(999),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.28),
                                    blurRadius: 6,
                                  ),
                                ],
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isAudioPlaying
                                        ? Icons.graphic_eq_rounded
                                        : Icons.pause_rounded,
                                    size: 12,
                                    color: scheme.onPrimary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        // 右上角毛玻璃菜单按钮
                        Positioned(
                          right: 7,
                          top: 7,
                          child: AnimatedOpacity(
                            opacity: showOverlayControls ? 1.0 : 0.0,
                            duration: const Duration(milliseconds: 160),
                            child: IgnorePointer(
                              ignoring: !showOverlayControls,
                              child: VwMenuBtn(
                                voiceWork: widget.voiceWork,
                                frostedCircle: true,
                                buttonSize: 28,
                                iconSize: 16,
                                onMenuOpenChanged: (open) {
                                  if (mounted && _menuOpen != open) {
                                    setState(() => _menuOpen = open);
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                        // 右下角毛玻璃圆形播放/暂停按钮 (桌面悬停或正在播放时浮现)
                        if (!widget.isNarrow || isThisWorkPlaying)
                          Positioned(
                            right: 8,
                            bottom: 8,
                            child: AnimatedOpacity(
                              opacity:
                                  showOverlay || isThisWorkPlaying ? 1.0 : 0.0,
                              duration: const Duration(milliseconds: 160),
                              child: IgnorePointer(
                                ignoring: !(showOverlay || isThisWorkPlaying),
                                child: Tooltip(
                                  message: isThisWorkPlaying && isAudioPlaying
                                      ? '暂停'
                                      : '播放作品',
                                  child: Material(
                                    color: scheme.primary.withValues(alpha: 0.92),
                                    shape: const CircleBorder(),
                                    elevation: 4,
                                    shadowColor:
                                        Colors.black.withValues(alpha: 0.36),
                                    clipBehavior: Clip.antiAlias,
                                    child: InkWell(
                                      onTap: widget.onPlayTap,
                                      child: SizedBox(
                                        width: 34,
                                        height: 34,
                                        child: Icon(
                                          isThisWorkPlaying && isAudioPlaying
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          size: 20,
                                          color: scheme.onPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            // 作品标题 (最多两行)
            Text(
              widget.voiceWork.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.0,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected
                    ? scheme.primary
                    : (customTitleColor ?? apple.textPrimary),
                height: 1.28,
              ),
            ),
            const SizedBox(height: 3),
            // 元数据次行: RJ 号 / 首要 CV
            if (hasSourceId || cvLabel.isNotEmpty)
              Row(
                children: [
                  if (hasSourceId)
                    Text(
                      widget.voiceWork.sourceId,
                      style: TextStyle(
                        fontSize: 11.0,
                        fontWeight: FontWeight.w500,
                        color: selected ? scheme.primary : apple.textTertiary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        height: 1.2,
                      ),
                    ),
                  if (hasSourceId && cvLabel.isNotEmpty)
                    Text(
                      ' · ',
                      style: TextStyle(
                        fontSize: 11.0,
                        color: apple.textTertiary,
                        height: 1.2,
                      ),
                    ),
                  if (cvLabel.isNotEmpty)
                    Expanded(
                      child: Text(
                        cvLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.0,
                          color: apple.textSecondary,
                          height: 1.2,
                        ),
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// 精简列表视图单行。
class _WorkListRow extends ConsumerWidget {
  const _WorkListRow({
    required this.voiceWork,
    required this.originalIndex,
    required this.onTap,
  });

  final VoiceWork voiceWork;
  final int originalIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(_voiceWorkSelectedProvider(originalIndex));
    final isThisWorkPlaying =
        ref.watch(_voiceWorkPlayingProvider(originalIndex));
    final ts = ref.watch(textSettingsProvider).valueOrNull;
    final ui = ref.watch(uiSettingsProvider).valueOrNull;

    final scheme = Theme.of(context).colorScheme;
    final apple = context.appleColors;
    final isDark = apple.isDark;
    final compact = ui?.listDensity == 'compact';
    final themeHue = resolveThemeHueSource(scheme, kDefaultThemeSeed);
    final customColor =
        ts?.panelTextColor?.resolve(apple.textPrimary, themeHue);
    final cvLabel = _primaryCvLabel(voiceWork);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: isDark ? 0.14 : 0.08)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          hoverColor: selected
              ? scheme.primary.withValues(alpha: isDark ? 0.18 : 0.11)
              : apple.hoverFill,
          highlightColor: apple.selectedFill,
          child: Padding(
            padding: EdgeInsets.symmetric(
              vertical: compact ? 5.0 : 8.0,
              horizontal: 10.0,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Stack(
                  children: [
                    ImageThumbnail(
                      imagePath: voiceWork.coverPath,
                      imageWidth: 56,
                      imageHeight: 56,
                      borderRadius: 9,
                      enablePreviewOnTap: false,
                    ),
                    if (isThisWorkPlaying)
                      Positioned(
                        right: 3,
                        bottom: 3,
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.graphic_eq_rounded,
                            size: 11,
                            color: scheme.onPrimary,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        voiceWork.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: ts?.panelTextSize ?? 13.5,
                          fontWeight: selected
                              ? FontWeight.w600
                              : fontWeightFor(ts?.panelTextWeight ?? 500),
                          color: selected
                              ? scheme.primary
                              : (customColor ?? apple.textPrimary),
                          height: 1.3,
                        ),
                      ),
                      if (voiceWork.sourceId.isNotEmpty || cvLabel.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Row(
                            children: [
                              if (voiceWork.sourceId.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 1,
                                  ),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? scheme.primary.withValues(
                                            alpha: isDark ? 0.22 : 0.12,
                                          )
                                        : apple.hoverFill,
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    voiceWork.sourceId,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: selected
                                          ? scheme.primary
                                          : apple.textSecondary,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              if (voiceWork.sourceId.isNotEmpty &&
                                  cvLabel.isNotEmpty)
                                const SizedBox(width: 6),
                              if (cvLabel.isNotEmpty)
                                Expanded(
                                  child: Text(
                                    cvLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: apple.textSecondary,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                VwMenuBtn(voiceWork: voiceWork),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final _voiceWorkSelectedProvider =
    Provider.autoDispose.family<bool, int>((ref, index) {
  return index ==
      ref.watch(voiceWorkProvider.select((state) => state.selectedIndex));
});

final _voiceWorkPlayingProvider =
    Provider.autoDispose.family<bool, int>((ref, index) {
  final filterPlaying = ref.watch(isSelectedFilterPlaying);
  if (!filterPlaying) return false;
  return index ==
      ref.watch(voiceWorkProvider.select((state) => state.playingIndex));
});
