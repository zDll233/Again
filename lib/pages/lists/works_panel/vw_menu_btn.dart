import 'dart:io';

import 'package:again/models/voice_work.dart';
import 'package:again/services/database/voice_updater.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class VwMenuBtn extends ConsumerWidget {
  final VoiceWork voiceWork;

  /// 为 true 时渲染为毛玻璃深色圆形浮层按钮 (用于封面网格卡片右上角)。
  final bool frostedCircle;
  final double iconSize;
  final double buttonSize;

  /// 菜单开合状态回调, 用于父卡片在菜单打开时保持悬停浮层稳定显示。
  final ValueChanged<bool>? onMenuOpenChanged;

  static const Locale _zhCN = Locale('zh', 'CN');

  const VwMenuBtn({
    required this.voiceWork,
    this.frostedCircle = false,
    this.iconSize = 18.0,
    this.buttonSize = 30.0,
    this.onMenuOpenChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apple = context.appleColors;
    final destructiveColor =
        apple.isDark ? const Color(0xFFFF453A) : const Color(0xFFFF3B30);

    final categories =
        ref.watch(categoryProvider.select((state) => state.values));
    final targetCategories = categories
        .where((cate) => cate != 'All' && cate != voiceWork.category)
        .toList();
    final cvs = getCvList(voiceWork.title)
        .where((cv) => cv.trim().isNotEmpty)
        .toList();

    final menuStyle = _buildMenuStyle(apple);
    final itemStyle = _buildMenuItemStyle(apple);
    final destructiveStyle = _buildMenuItemStyle(
      apple,
      foregroundColor: destructiveColor,
      iconColor: destructiveColor,
      fontWeight: FontWeight.w500,
    );
    final submenuChevron = WidgetStateProperty.resolveWith<Widget?>((states) {
      final disabled = states.contains(WidgetState.disabled);
      return Icon(
        Icons.chevron_right_rounded,
        size: 16,
        color: disabled
            ? apple.textTertiary.withValues(alpha: 0.55)
            : apple.textTertiary,
      );
    });

    final sourceId = voiceWork.sourceId;
    final sourceIdValid = isSourceIdValid(sourceId);

    return MenuAnchor(
      style: menuStyle,
      alignmentOffset: const Offset(0, 4),
      onOpen: () => onMenuOpenChanged?.call(true),
      onClose: () => onMenuOpenChanged?.call(false),
      menuChildren: [
        MenuItemButton(
          style: itemStyle,
          leadingIcon: const Icon(Icons.content_copy_rounded),
          onPressed: sourceIdValid
              ? () => Clipboard.setData(ClipboardData(text: sourceId))
              : null,
          child: Text(
            sourceId.isEmpty ? '无编号' : '复制 $sourceId',
            locale: _zhCN,
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        Divider(height: 9, thickness: 0.5, color: apple.hairline),
        SubmenuButton(
          style: itemStyle,
          menuStyle: menuStyle,
          alignmentOffset: const Offset(4, -6),
          leadingIcon: const Icon(Icons.person_outline_rounded),
          submenuIcon: submenuChevron,
          menuChildren: [
            for (final cvName in cvs)
              MenuItemButton(
                style: itemStyle,
                onPressed: () => ref
                    .read(cvProvider.notifier)
                    .selectFromVoiceWork(cvName, voiceWork.category),
                child: Text(cvName, locale: _zhCN),
              ),
          ],
          child: const Text('查看声优', locale: _zhCN),
        ),
        SubmenuButton(
          style: itemStyle,
          menuStyle: menuStyle,
          alignmentOffset: const Offset(4, -6),
          leadingIcon: const Icon(Icons.drive_file_move_outlined),
          submenuIcon: submenuChevron,
          menuChildren: [
            for (final cate in targetCategories)
              MenuItemButton(
                style: itemStyle,
                onPressed: () => ref
                    .read(voiceWorkProvider.notifier)
                    .changeCategory(voiceWork, cate),
                child: Text(cate, locale: _zhCN),
              ),
          ],
          child: const Text('移动到分类', locale: _zhCN),
        ),
        Divider(height: 9, thickness: 0.5, color: apple.hairline),
        MenuItemButton(
          style: destructiveStyle,
          leadingIcon: const Icon(Icons.delete_outline_rounded),
          onPressed: () =>
              ref.read(voiceWorkProvider.notifier).deleteVoiceWork(voiceWork),
          child: Text(
            Platform.isWindows ? '移至回收站' : '删除作品',
            locale: _zhCN,
          ),
        ),
      ],
      builder: (context, controller, child) {
        void toggleMenu() {
          if (controller.isOpen) {
            controller.close();
          } else {
            controller.open();
          }
        }

        if (frostedCircle) {
          return Tooltip(
            message: '更多操作',
            child: Material(
              color: const Color(0xA6141416),
              shape: CircleBorder(
                side: BorderSide(
                  color: Colors.white.withValues(alpha: 0.16),
                  width: 0.5,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: toggleMenu,
                hoverColor: Colors.white.withValues(alpha: 0.16),
                child: SizedBox(
                  width: buttonSize,
                  height: buttonSize,
                  child: Icon(
                    Icons.more_horiz_rounded,
                    size: iconSize,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
              ),
            ),
          );
        }

        return IconButton(
          onPressed: toggleMenu,
          tooltip: '更多操作',
          style: IconButton.styleFrom(
            hoverColor: apple.hoverFill,
            highlightColor: apple.selectedFill,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          iconSize: iconSize,
          padding: EdgeInsets.zero,
          constraints: BoxConstraints.tightFor(
            width: buttonSize,
            height: buttonSize,
          ),
          icon: Icon(
            Icons.more_horiz_rounded,
            color: apple.textSecondary,
          ),
        );
      },
    );
  }

  static MenuStyle _buildMenuStyle(AppleColors apple) {
    return MenuStyle(
      backgroundColor: WidgetStatePropertyAll(apple.elevated),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(14),
      shadowColor: WidgetStatePropertyAll(
        Colors.black.withValues(alpha: apple.isDark ? 0.48 : 0.16),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: apple.hairline, width: 0.5),
        ),
      ),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(vertical: 6)),
      minimumSize: const WidgetStatePropertyAll(Size(168, 0)),
      maximumSize: const WidgetStatePropertyAll(Size(280, 360)),
    );
  }

  static ButtonStyle _buildMenuItemStyle(
    AppleColors apple, {
    Color? foregroundColor,
    Color? iconColor,
    FontWeight fontWeight = FontWeight.w400,
  }) {
    final fg = foregroundColor ?? apple.textPrimary;
    final ic = iconColor ?? apple.textSecondary;
    return ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 34)),
      maximumSize: const WidgetStatePropertyAll(Size(double.infinity, 36)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 12),
      ),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      foregroundColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return apple.textTertiary;
        }
        return fg;
      }),
      iconColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return apple.textTertiary;
        }
        return ic;
      }),
      iconSize: const WidgetStatePropertyAll(15),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.pressed)) {
          return apple.selectedFill;
        }
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.focused)) {
          return apple.hoverFill;
        }
        return Colors.transparent;
      }),
      textStyle: WidgetStatePropertyAll(
        TextStyle(
          fontSize: 13,
          fontWeight: fontWeight,
          height: 1.2,
        ),
      ),
    );
  }
}
