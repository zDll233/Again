import 'package:again/common/const.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 作品视图切换按钮 (封面网格 / 精简列表); 歌词界面隐藏。
class WorksViewToggleBtn extends ConsumerWidget {
  const WorksViewToggleBtn({
    super.key,
    this.buttonSize = 34.0,
  });

  final double buttonSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showLyricPanel = ref.watch(
      miscUIProvider.select((state) => state.showLyricPanel),
    );
    if (showLyricPanel) return const SizedBox.shrink();

    final mode = ref.watch(worksViewModeProvider);
    final isGrid = mode == kWorksViewGrid;
    final apple = context.appleColors;

    return IconButton(
      onPressed: () => ref.read(worksViewModeProvider.notifier).toggle(),
      style: IconButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        hoverColor: apple.hoverFill,
        highlightColor: apple.selectedFill,
      ),
      iconSize: 19,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(
        width: buttonSize,
        height: buttonSize,
      ),
      tooltip: isGrid ? '切换为列表视图' : '切换为封面网格',
      icon: Icon(
        isGrid ? Icons.grid_view_rounded : Icons.view_list_rounded,
        color: apple.textSecondary,
      ),
    );
  }
}
