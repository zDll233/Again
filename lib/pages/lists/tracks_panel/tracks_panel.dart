import 'dart:io';

import 'package:again/models/voice_work.dart';
import 'package:again/pages/components/image_thumbnail.dart';
import 'package:again/pages/lists/tracks_panel/tracks_list.dart';
import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/database/voice_updater.dart';
import 'package:again/services/ui/presentation/voice_item/voice_item_state.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class TracksPanel extends ConsumerWidget {
  const TracksPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedWork = ref.watch(
      voiceWorkProvider.select((state) => state.cachedSelectedItem),
    );
    final trackCount =
        ref.watch(voiceItemProvider.select((state) => state.values.length));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (selectedWork != null)
          _WorkDetailHeader(work: selectedWork, trackCount: trackCount)
        else
          _EmptyTracksHeader(trackCount: trackCount),
        const Expanded(child: TracksListView()),
      ],
    );
  }
}

/// 选中作品时的详情头: 72×72 圆角封面 + 标题 + RJ/可点击 CV 胶囊 + 播放与操作栏。
class _WorkDetailHeader extends ConsumerWidget {
  const _WorkDetailHeader({
    required this.work,
    required this.trackCount,
  });

  final VoiceWork work;
  final int trackCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    final isDark = apple.isDark;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final isSelectedWorkPlaying = ref.watch(isSelectedVoiceWorkPlaying);
    final isAudioPlaying =
        ref.watch(audioProvider.select((state) => state.isPlaying));
    final showPause = isSelectedWorkPlaying && isAudioPlaying;

    final cvs = work.title.contains('-')
        ? getCvList(work.title).where((c) => c.trim().isNotEmpty).toList()
        : const <String>[];

    void onPlayOrPauseTap() {
      if (isSelectedWorkPlaying) {
        ref.read(audioProvider.notifier).switchPauseResume();
        return;
      }
      if (trackCount > 0) {
        ref.read(voiceItemProvider.notifier).onSelected(0);
      }
    }

    return Container(
      padding: EdgeInsets.fromLTRB(
        isNarrow ? 14 : 16,
        isNarrow ? 10 : 14,
        isNarrow ? 12 : 14,
        12,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: apple.hairline, width: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 72×72 圆角封面 (点击可查看大图)
              ImageThumbnail(
                imagePath: work.coverPath,
                imageSize: 72,
                borderRadius: 12,
                enablePreviewOnTap: true,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      work.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: apple.textPrimary,
                        letterSpacing: -0.2,
                        height: 1.28,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 5,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (work.sourceId.isNotEmpty)
                          Tooltip(
                            message: '点击复制 ${work.sourceId}',
                            child: InkWell(
                              onTap: () {
                                Clipboard.setData(
                                  ClipboardData(text: work.sourceId),
                                );
                              },
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6.5,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: apple.hoverFill,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: apple.hairline,
                                    width: 0.5,
                                  ),
                                ),
                                child: Text(
                                  work.sourceId,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: apple.textSecondary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    height: 1.2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        for (final cv in cvs)
                          Tooltip(
                            message: '筛选声优：$cv',
                            child: InkWell(
                              onTap: () => ref
                                  .read(cvProvider.notifier)
                                  .selectFromVoiceWork(cv, work.category),
                              borderRadius: BorderRadius.circular(999),
                              hoverColor: scheme.primary.withValues(
                                alpha: isDark ? 0.18 : 0.12,
                              ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7.5,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.primary.withValues(
                                    alpha: isDark ? 0.14 : 0.08,
                                  ),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.person_rounded,
                                      size: 11.5,
                                      color: scheme.primary,
                                    ),
                                    const SizedBox(width: 3),
                                    Text(
                                      cv,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w500,
                                        color: scheme.primary,
                                        height: 1.2,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 简洁操作栏: 强调色播放/暂停胶囊 + 音轨数 + 定位/目录/排序
          Row(
            children: [
              Material(
                color: trackCount > 0 || isSelectedWorkPlaying
                    ? scheme.primary
                    : apple.hoverFill,
                borderRadius: BorderRadius.circular(999),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: trackCount > 0 || isSelectedWorkPlaying
                      ? onPlayOrPauseTap
                      : null,
                  child: Container(
                    height: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          showPause
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 17,
                          color: trackCount > 0 || isSelectedWorkPlaying
                              ? scheme.onPrimary
                              : apple.textTertiary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          showPause ? '暂停' : '播放',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: trackCount > 0 || isSelectedWorkPlaying
                                ? scheme.onPrimary
                                : apple.textTertiary,
                            height: 1.2,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$trackCount 首音轨',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: apple.textSecondary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const Spacer(),
              const _TracksHeaderActions(),
            ],
          ),
        ],
      ),
    );
  }
}

/// 未选中作品时的精简音轨页头。
class _EmptyTracksHeader extends StatelessWidget {
  const _EmptyTracksHeader({required this.trackCount});

  final int trackCount;

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    return Container(
      padding: EdgeInsets.fromLTRB(
        isNarrow ? 14 : 16,
        isNarrow ? 8 : 12,
        isNarrow ? 10 : 12,
        isNarrow ? 6 : 8,
      ),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: apple.hairline, width: 0.5),
        ),
      ),
      child: Row(
        children: [
          Text(
            '音轨',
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
              color: apple.hoverFill,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$trackCount',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: apple.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
                height: 1.2,
              ),
            ),
          ),
          const Spacer(),
          const _TracksHeaderActions(),
        ],
      ),
    );
  }
}

/// 音轨区通用次级操作按钮组 (定位 / 打开目录 / 排序)。
class _TracksHeaderActions extends ConsumerWidget {
  const _TracksHeaderActions();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uiService = ref.watch(uiServiceProvider);
    final sort = ref.watch(voiceItemProvider.select((state) => state.sort));
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    final btnStyle = IconButton.styleFrom(
      hoverColor: apple.hoverFill,
      highlightColor: apple.selectedFill,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
    const btnConstraints = BoxConstraints.tightFor(width: 30, height: 30);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Android / 窄屏放在顶栏; 宽屏保留在音轨操作栏
        if (!Platform.isAndroid && !isNarrow)
          IconButton(
            style: btnStyle,
            constraints: btnConstraints,
            padding: EdgeInsets.zero,
            icon: Icon(
              Icons.my_location_rounded,
              size: 17,
              color: apple.textSecondary,
            ),
            tooltip: '定位到当前播放位置',
            onPressed: uiService.onLocateBtnPressed,
          ),
        // Windows 专属: 资源管理器定位
        if (Platform.isWindows)
          IconButton(
            style: btnStyle,
            constraints: btnConstraints,
            padding: EdgeInsets.zero,
            icon: Icon(
              Icons.folder_open_rounded,
              size: 17,
              color: apple.textSecondary,
            ),
            tooltip: '打开所在目录',
            onPressed: uiService.revealInExplorerView,
          ),
        PopupMenuButton<VoiceItemSort>(
          tooltip: '音轨排序',
          initialValue: sort,
          onSelected: (value) =>
              ref.read(voiceItemProvider.notifier).setSortOrder(value),
          itemBuilder: (context) {
            return [
              for (final s in VoiceItemSort.values)
                PopupMenuItem<VoiceItemSort>(
                  value: s,
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 16,
                        child: s == sort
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
                          fontWeight:
                              s == sort ? FontWeight.w600 : FontWeight.w400,
                          color: s == sort
                              ? scheme.primary
                              : apple.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
            ];
          },
          child: Tooltip(
            message: '音轨排序',
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
              ),
              alignment: Alignment.center,
              child: Icon(
                Icons.swap_vert_rounded,
                size: 18,
                color: apple.textSecondary,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
