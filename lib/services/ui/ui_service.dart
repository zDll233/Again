import 'dart:async';
import 'dart:io';

import 'package:again/common/const.dart';
import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/history/history_manager.dart';
import 'package:again/services/ui/presentation/filter/sort_oder/sort_order_state.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:again/services/window_setup.dart';
import 'package:again/utils/log.dart';
import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_acrylic/flutter_acrylic.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import 'package:window_manager/window_manager.dart';

import 'package:path/path.dart' as p;

class UIService {
  final Ref ref;
  UIService(this.ref);

  final cateScrollController = ItemScrollController();
  final cvScrollController = ItemScrollController();
  final worksScrollController = ItemScrollController();
  final tracksScrollController = ItemScrollController();

  /// 网格视图下的作品定位回调 (由 WorksListView 注册/注销)。
  void Function(int index)? worksGridScrollToIndex;

  Future<void> filterSelected() async {
    final voiceWorkNotifier = ref.read(voiceWorkProvider.notifier);

    if (ref.read(isSelectedFilterPlaying)) {
      await voiceWorkNotifier
          .onSelected(ref.read(voiceWorkProvider).playingIndex);
    } else {
      voiceWorkNotifier.cacheSelectedIndexAndItem(-1);

      final voiceItemNotifier = ref.read(voiceItemProvider.notifier);
      voiceItemNotifier.clearValues();
    }
  }

  Map<String, dynamic> get cachedPlayingItems {
    try {
      return {
        'sortOrder': ref.read(sortOrderProvider).cachedPlayingItem!,
        'category': ref.read(categoryProvider).cachedPlayingItem!,
        'cv': ref.read(cvProvider).cachedPlayingItem,
        'voiceWork': ref.read(voiceWorkProvider).cachedPlayingItem,
        'voiceItem': ref.read(voiceItemProvider).cachedPlayingItem,
      };
    } catch (e) {
      Log.debug('Error getting playingItems.\n$e.');
      return {};
    }
  }

  Map<String, dynamic> get cachedSelectedItems {
    try {
      return {
        'sortOrder': ref.read(sortOrderProvider).cachedSelectedItem!,
        'category': ref.read(categoryProvider).cachedSelectedItem!,
        'cv': ref.read(cvProvider).cachedSelectedItem!,
        'voiceWork': ref.read(voiceWorkProvider).cachedSelectedItem,
        'voiceItem': ref.read(voiceItemProvider).cachedSelectedItem,
      };
    } catch (e) {
      Log.debug('Error getting selectedItems.\n$e');
      return {};
    }
  }

  void setPlayingIndexByCache(Map<String, dynamic> playingItems) {
    try {
      ref
          .read(sortOrderProvider.notifier)
          .setPlayingIndexByValue(playingItems['sortOrder'] as SortOrder);
      ref
          .read(categoryProvider.notifier)
          .setPlayingIndexByValue(playingItems['category'] as String);
      ref
          .read(cvProvider.notifier)
          .setPlayingIndexByValue(playingItems['cv'] as String);
      ref
          .read(voiceWorkProvider.notifier)
          .setPlayingIndexByValue(playingItems['voiceWork']);
      ref
          .read(voiceItemProvider.notifier)
          .setPlayingIndexByValue(playingItems['voiceItem']);
    } catch (e) {
      Log.debug('Error setting playingIndex by map.\n$e');
    }
  }

  void setSelectedIndexByCache(Map<String, dynamic> selectedItems) {
    try {
      ref
          .read(sortOrderProvider.notifier)
          .setSelectedIndexByValue(selectedItems['sortOrder'] as SortOrder);
      ref
          .read(categoryProvider.notifier)
          .setSelectedIndexByValue(selectedItems['category'] as String);
      ref
          .read(cvProvider.notifier)
          .setSelectedIndexByValue(selectedItems['cv'] as String);
      ref
          .read(voiceWorkProvider.notifier)
          .setSelectedIndexByValue(selectedItems['voiceWork']);
      ref
          .read(voiceItemProvider.notifier)
          .setSelectedIndexByValue(selectedItems['voiceItem']);
    } catch (e) {
      Log.debug('Error setting selectedIndex by map.\n$e');
    }
  }

  void cacheAllPlayingState() {
    ref.read(sortOrderProvider.notifier).cachePlayingState();
    ref.read(categoryProvider.notifier).cachePlayingState();
    ref.read(cvProvider.notifier).cachePlayingState();
    ref.read(voiceWorkProvider.notifier).cachePlayingState();

    ref.read(voiceItemProvider.notifier).cachePlayingState();
    // 生成随机播放列表
    if (ref.read(audioProvider).isShufflePlay) {
      shufflePlayingState();
    }
  }

  void restoreAllPlayingState() {
    ref.read(sortOrderProvider.notifier).restorePlayingState();
    ref.read(categoryProvider.notifier).restorePlayingState();
    ref.read(cvProvider.notifier).restorePlayingState();
    ref.read(voiceWorkProvider.notifier).restorePlayingState();

    ref.read(voiceItemProvider.notifier).restorePlayingState();
    if (ref.read(audioProvider).isShufflePlay) {
      restoreShuffledState();
    }
  }

  void shufflePlayingState() {
    final voiceItemState = ref.read(voiceItemProvider);
    if (!voiceItemState.isPlaying) return;

    final shuffledValues = List.of(voiceItemState.playingValues)..shuffle();
    final newPlayingIndex =
        shuffledValues.indexOf(voiceItemState.cachedPlayingItem!);

    ref.read(voiceItemProvider.notifier).cachePlayingState(
        playingIndex: newPlayingIndex, playingValues: shuffledValues);
  }

  void restoreShuffledState() {
    final voiceItemState = ref.read(voiceItemProvider);
    final viNotifier = ref.read(voiceItemProvider.notifier);

    // isPlaying时shuffle需要重新赋值playingIndex
    final restoredValues = List.of(voiceItemState.playingValues)
      ..sort((a, b) => compareNatural(a.title, b.title));

    // selectedIndex
    final restoredSelectedIndex = voiceItemState.isPlaying
        ? restoredValues.indexOf(voiceItemState.cachedPlayingItem!)
        : -1;

    viNotifier.restorePlayingState(
        selectedIndex: restoredSelectedIndex, values: restoredValues);
    viNotifier.cacheSelectedIndexAndItem(restoredSelectedIndex);
  }

  void removeShuffledState() {
    final voiceItemNotifier = ref.read(voiceItemProvider.notifier);
    final voiceItemState = ref.read(voiceItemProvider);

    // playingValues按title排序
    final newPlayingValues = List.of(voiceItemState.playingValues)
      ..sort((a, b) => compareNatural(a.title, b.title));

    // playingIndex
    final newPlayingIndex =
        newPlayingValues.indexOf(voiceItemState.cachedPlayingItem!);
    voiceItemNotifier.cachePlayingState(
        playingIndex: newPlayingIndex, playingValues: newPlayingValues);
  }

  Future<void> revealInExplorerView() async {
    // Windows 专属功能 (资源管理器定位), 其他平台无操作
    if (!Platform.isWindows) return;
    if (ref.read(isSelectedVoiceWorkPlaying)) {
      selectPlayingVoiceItem();
    } else {
      String path = '';
      final vwProvider = ref.read(voiceWorkProvider);
      final selectedIndex = vwProvider.selectedIndex;

      if (selectedIndex != -1) {
        final selectedVw = vwProvider.selectedItem;
        path = p.join(selectedVw.directoryPath, selectedVw.sourceId);
      } else {
        final vwRootDirPath =
            (await ref.read(configJsonProvider).read())['voiceWorkRoot'] ?? '';
        final cate = ref.read(categoryProvider).cachedSelectedItem;
        path = p.join(vwRootDirPath, cate == null || cate == 'All' ? '' : cate);
      }

      Process.run('explorer "$path"', []);
    }
  }

  void selectPlayingVoiceItem() {
    // Windows 专属功能 (资源管理器定位), 其他平台无操作
    if (!Platform.isWindows) return;
    // flutter will replace " with /" in arg list. weird
    // code below doesn't work
    // Process.run('explorer', ['/select,', '"$playingViPath"']); // wrap path in "" so that Windows can resolve it
    Process.run(
        'explorer /select, "${ref.read(voiceItemProvider).cachedPlayingVoiceItemPath}"',
        []);
  }

  /// Resets the filters(sortorder excluded) and scrolls to the top.
  Future<void> onResetFilterPressed() async {
    ref.read(categoryProvider.notifier).cacheSelectedIndexAndItem(0);
    await ref.read(cvProvider.notifier).onSelected(0);

    _scrollToTop();
  }

  void _scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollToIndex(cateScrollController, 0);
      scrollToIndex(cvScrollController, 0);
      scrollWorksToIndex(0);
    });
  }

  /// 滚动作品区域到指定索引 (自动适配列表视图与网格视图)。
  void scrollWorksToIndex(int index) {
    if (index < 0) return;
    if (worksScrollController.isAttached) {
      scrollToIndex(worksScrollController, index);
    } else {
      worksGridScrollToIndex?.call(index);
    }
  }

  void scrollToIndex(ItemScrollController controller, int index,
      {int duration = 200, Curve curve = Curves.linear}) {
    if (index >= 0 && controller.isAttached) {
      controller.scrollTo(
        index: index,
        duration: Duration(milliseconds: duration),
        curve: curve,
      );
    }
  }

  /// Locates the playing item by restoring PlayingStates and scrolling to it.
  void onLocateBtnPressed() {
    if (!ref.read(isSelectedVoiceWorkPlaying)) {
      restoreAllPlayingState();
    }
    scrollToSelectedIndex();
  }

  /// 打开正在播放的音轨列表, 只滚动音轨列表, 不改变作品列表位置。
  void openTracksPanel() {
    if (!ref.read(isSelectedVoiceWorkPlaying)) {
      restoreAllPlayingState();
    }
    ref.read(listsPanelPageProvider.notifier).state = 1;
    ref.read(miscUIProvider.notifier).hideLyricPanel();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        scrollToIndex(
          tracksScrollController,
          ref.read(voiceItemProvider).selectedIndex,
        );
      });
    });
  }

  /// 滚动四个列表到各自选中项。
  /// 双层 addPostFrameCallback 是刻意的, 不要合并成单层:
  /// - 第一层: 等 restoreAllPlayingState 修改的 state 触发列表 rebuild 完成
  ///   (点击事件发生在帧间, 当帧 build 已结束, 回调执行时列表还是旧内容,
  ///   此时滚动会滚错位置或索引越界);
  /// - 第二层: 等 ScrollablePositionedList 完成 item 布局与位置测量
  ///   (itemPositionsListener 在布局后才更新, scrollTo 依赖它计算滚动目标,
  ///   一帧内位置数据未就绪会导致滚动失败/位置不准)。
  void scrollToSelectedIndex() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        scrollToIndex(
            cateScrollController, ref.read(categoryProvider).selectedIndex);
        scrollToIndex(cvScrollController, ref.read(cvProvider).selectedIndex);
        scrollWorksToIndex(ref.read(voiceWorkProvider).selectedIndex);

        // final tracksIdx = ref.read(audioProvider).isShufflePlay
        //     ? ref.read(voiceItemProvider).selectedIndex
        //     : ref.read(voiceItemProvider).playingIndex;
        scrollToIndex(
            tracksScrollController, ref.read(voiceItemProvider).selectedIndex);
      });
    });
  }

  Future<void> onExit() async {
    await ref.read(historyManagerProvider).saveHistory();

    // Android 无窗口概念, 由系统回收; 无需显式退出
    if (!Platform.isWindows) return;

    // 不要用windowManager.destroy()，有明显的卡顿
    windowManager
      ..setPreventClose(false)
      ..close();
  }

  /// 保存状态并隐藏到系统托盘（不退出）。仅 Windows 生效。
  Future<void> hideToTray() async {
    await ref.read(historyManagerProvider).saveHistory();
    if (Platform.isWindows) {
      windowManager.hide();
    }
  }

  /// 窗口关闭请求: 根据设置决定隐藏到托盘还是退出。
  /// Android 上系统返回键走 [onExit] 语义 (保存历史后退出)。
  Future<void> onWindowClose() async {
    final config = await ref.read(configJsonProvider).read();
    if (config['closeToTray'] ?? kDefaultCloseToTray) {
      await hideToTray();
    } else {
      await onExit();
    }
  }

  /// 应用窗口背景效果: transparent 全透明 / acrylic 毛玻璃 / opaque 不透明。
  /// 仅 Windows 生效 (系统级 acrylic 窗口效果)。
  Future<void> applyWindowEffect(String effect, {bool isDark = true}) async {
    if (Platform.isWindows) {
      await applyWindowEffectStandalone(effect, isDark: isDark);
    }
  }
}

/// 独立应用窗口背景效果 (不依赖 Riverpod, 供启动早期 main.dart 在窗口
/// 显示前调用, 避免启动后效果延迟出现)。
Future<void> applyWindowEffectStandalone(
  String effect, {
  bool isDark = true,
}) async {
  if (const bool.fromEnvironment('OPAQUE_BG')) return;
  try {
    Log.info('applyWindowEffect: $effect');
    switch (effect) {
      case WINDOW_EFFECT_TRANSPARENT:
        await Window.setEffect(
          effect: WindowEffect.transparent,
          color: const Color(0xCC222222),
        );
        // 切走亚克力时 DWM frame 扩展会留下顶部 1px 亮边, 归零后与冷启动一致
        await resetWindowBackdropResidue();
      case WINDOW_EFFECT_OPAQUE:
        await Window.setEffect(
          effect: WindowEffect.solid,
          color: isDark ? const Color(0xFF141416) : const Color(0xFFFFFFFF),
        );
        await resetWindowBackdropResidue();
      default: // WINDOW_EFFECT_ACRYLIC
        await Window.setEffect(
          effect: WindowEffect.acrylic,
          // tint 很浅 (25%), 模糊的桌面背景清晰透出。
          color: const Color(0x40262A33),
        );
    }
    Log.info('applyWindowEffect: $effect done');
  } catch (e, s) {
    Log.error('applyWindowEffect failed.\n$e.\n$s');
  }
}
