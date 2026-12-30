import 'package:again/pages/settings/components/color_picker_dialog.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/text_settings.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// 设置页分区小标题 (macOS / iOS 分组列表风格)。
class SettingsSectionTitle extends StatelessWidget {
  final String title;

  const SettingsSectionTitle({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: apple.textSecondary,
          letterSpacing: 0.1,
        ),
      ),
    );
  }
}

/// 苹果风格分组圆角卡片 (`12px` 圆角, `apple.card` 底色, `0.5px` `apple.hairline` 描边,
/// 项间缩进 `0.5px` 分隔线; 可选底部「恢复本区默认」克制文字按钮)。
class SettingsCard extends StatelessWidget {
  final List<Widget> children;
  final double dividerIndent;
  final String? resetLabel;
  final VoidCallback? onReset;

  const SettingsCard({
    super.key,
    required this.children,
    this.dividerIndent = 48.0,
    this.resetLabel,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: apple.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: apple.hairline, width: 0.5),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < children.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 0.5,
                        thickness: 0.5,
                        indent: dividerIndent,
                        color: apple.hairline,
                      ),
                    children[i],
                  ],
                ],
              ),
            ),
          ),
          if (onReset != null)
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(top: 6, right: 4),
                child: SettingsSectionResetButton(
                  label: resetLabel ?? '恢复本区默认',
                  onPressed: onReset!,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 分组卡片底部克制的「恢复本区默认」文字按钮。
class SettingsSectionResetButton extends StatefulWidget {
  const SettingsSectionResetButton({
    super.key,
    this.label = '恢复本区默认',
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  State<SettingsSectionResetButton> createState() =>
      _SettingsSectionResetButtonState();
}

class _SettingsSectionResetButtonState
    extends State<SettingsSectionResetButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: _hovered ? scheme.primary : apple.textTertiary,
            ),
          ),
        ),
      ),
    );
  }
}

/// 苹果风格原生开关行 (`CupertinoSwitch`, 无杂乱独立重置图标)。
class SettingsSwitchRow extends StatelessWidget {
  const SettingsSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.icon,
    this.indent = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool indent;

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(indent ? 38 : 16, 10, 14, 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 19, color: apple.textSecondary),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: apple.textPrimary,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: apple.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Transform.scale(
            scale: 0.84,
            alignment: Alignment.centerRight,
            child: CupertinoSwitch(
              value: value,
              activeTrackColor: scheme.primary,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}

/// 苹果风格分段选择行 (`CupertinoSlidingSegmentedControl`)。
/// 窄屏下当选项 >= 3 时自动改为上下堆叠, 保证 360dp 手机宽度不挤压文字。
class SettingsSegmentedRow<T extends Object> extends StatelessWidget {
  const SettingsSegmentedRow({
    super.key,
    required this.title,
    required this.groupValue,
    required this.children,
    required this.onValueChanged,
    this.subtitle,
    this.icon,
    this.stackOnNarrow = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final T groupValue;
  final Map<T, String> children;
  final ValueChanged<T> onValueChanged;
  final bool stackOnNarrow;

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final shouldStack = isNarrow && (stackOnNarrow || children.length >= 3);

    final segmented = CupertinoSlidingSegmentedControl<T>(
      groupValue: groupValue,
      backgroundColor: apple.isDark
          ? Colors.white.withValues(alpha: 0.08)
          : Colors.black.withValues(alpha: 0.06),
      thumbColor: apple.isDark
          ? const Color(0xFF3A3A40)
          : const Color(0xFFFFFFFF),
      padding: const EdgeInsets.all(2.5),
      children: {
        for (final entry in children.entries)
          entry.key: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            child: Text(
              entry.value,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: entry.key == groupValue
                    ? FontWeight.w600
                    : FontWeight.w400,
                color: entry.key == groupValue
                    ? apple.textPrimary
                    : apple.textSecondary,
              ),
            ),
          ),
      },
      onValueChanged: (v) {
        if (v != null) onValueChanged(v);
      },
    );

    final header = Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 19, color: apple.textSecondary),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: apple.textPrimary,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: apple.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (!shouldStack) ...[
          const SizedBox(width: 12),
          segmented,
        ],
      ],
    );

    if (!shouldStack) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: header,
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          header,
          const SizedBox(height: 10),
          segmented,
        ],
      ),
    );
  }
}

/// 苹果风格滑杆设置行 (等宽数字读数 + 现代细滑杆, 无独立重置图标)。
class SettingsSliderRow extends StatelessWidget {
  const SettingsSliderRow({
    super.key,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.onChangeEnd,
    this.subtitle,
    this.icon,
    this.unit,
    this.divisions,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final double value;
  final double min;
  final double max;
  final String? unit;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 19, color: apple.textSecondary),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                    color: apple.textPrimary,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: apple.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: unit == null ? 28.0 : 46.0,
            child: Text(
              '${value.toStringAsFixed(0)}${unit ?? ''}',
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: apple.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: isNarrow ? 116 : 156,
            child: Slider(
              value: value.clamp(min, max).toDouble(),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
        ],
      ),
    );
  }
}

/// 苹果风格跳转/操作行 (图标 + 标题 + 可选副标题 + 可选右侧摘要 + 箭头)。
class SettingsNavigationRow extends StatefulWidget {
  const SettingsNavigationRow({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.titleColor,
    this.trailingText,
    this.showChevron = true,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final Color? titleColor;
  final String? trailingText;
  final bool showChevron;
  final VoidCallback onTap;

  @override
  State<SettingsNavigationRow> createState() => _SettingsNavigationRowState();
}

class _SettingsNavigationRowState extends State<SettingsNavigationRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: _hovered ? apple.hoverFill : Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              if (widget.icon != null) ...[
                Icon(
                  widget.icon,
                  size: 19,
                  color: widget.iconColor ?? apple.textSecondary,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: widget.titleColor ?? apple.textPrimary,
                      ),
                    ),
                    if (widget.subtitle != null &&
                        widget.subtitle!.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: apple.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.trailingText != null) ...[
                const SizedBox(width: 8),
                Text(
                  widget.trailingText!,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: apple.textSecondary,
                  ),
                ),
              ],
              if (widget.showChevron) ...[
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: apple.textTertiary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// 文字组标题样式: 固定字号字重, 不跟随「列表文字」设置
/// (设置页自身文案外观保持稳定, 不被列表文字设置连带修改)。
TextStyle textHeadingStyle(BuildContext context) => TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: context.appleColors.textSecondary,
    );

/// 文字组标题 (不可折叠): 组内每个文字位置为一行, 点击弹出编辑面板。
class SettingsTextGroup extends StatelessWidget {
  final String title;
  final List<Widget> children;

  const SettingsTextGroup({
    super.key,
    required this.title,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(isNarrow ? 12 : 16, 12, 16, 4),
          child: Text(title, style: textHeadingStyle(context)),
        ),
        ...children,
      ],
    );
  }
}

/// 文字位置入口行 (高级字体与颜色自定义子页使用):
/// 图标 + 名称 + 按当前设置渲染的示例文字 + 右箭头。
class SettingsTextPositionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sample;
  final TextStyle sampleStyle;
  final VoidCallback onTap;

  const SettingsTextPositionTile({
    super.key,
    required this.icon,
    required this.title,
    required this.sample,
    required this.sampleStyle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final apple = context.appleColors;
    return ListTile(
      dense: true,
      leading: Icon(
        icon,
        size: 20,
        color: apple.textSecondary,
      ),
      title: Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
          color: apple.textPrimary,
        ),
      ),
      subtitle: Text(
        sample,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: sampleStyle.copyWith(
          fontSize: 12.5,
          color: (sampleStyle.color ?? apple.textPrimary)
              .withValues(alpha: 0.78),
        ),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: apple.textTertiary,
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: isNarrow ? 10 : 16),
      onTap: onTap,
    );
  }
}

/// 小号"恢复默认"按钮 (高级文字编辑对话框内使用)。
class SettingsResetButton extends StatelessWidget {
  final VoidCallback onPressed;

  const SettingsResetButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    return IconButton(
      icon: Icon(
        Icons.refresh_rounded,
        size: 17,
        color: apple.textSecondary,
      ),
      tooltip: '恢复默认',
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 30, height: 30),
      visualDensity: VisualDensity.compact,
      onPressed: onPressed,
    );
  }
}

/// 颜色圆点。
class SettingsColorSwatch extends StatelessWidget {
  final Color color;

  const SettingsColorSwatch({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(
          color: apple.isDark
              ? Colors.white.withValues(alpha: 0.22)
              : Colors.black.withValues(alpha: 0.16),
        ),
      ),
    );
  }
}

/// 数值设置行 (高级文字编辑面板用): 名称 + 滑杆 + 当前值 + 恢复默认。
class SettingsTextSizeTile extends StatelessWidget {
  final String label;
  final double value;
  final double defaultValue;
  final double min;
  final double max;
  final IconData icon;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangedEnd;
  final VoidCallback onReset;
  final String? unit;
  final int? divisions;

  const SettingsTextSizeTile({
    super.key,
    required this.label,
    required this.value,
    required this.defaultValue,
    required this.onChanged,
    required this.onChangedEnd,
    required this.onReset,
    this.min = 10,
    this.max = 30,
    this.icon = Icons.format_size_rounded,
    this.unit,
    this.divisions,
  });

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final apple = context.appleColors;
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 20, color: apple.textSecondary),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 13.5, color: apple.textPrimary),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: isNarrow ? 8 : 14),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: unit == null ? 24.0 : 44.0,
            child: Text(
              '${value.toStringAsFixed(0)}${unit ?? ''}',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12.5,
                color: apple.textSecondary,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          SizedBox(
            width: isNarrow ? 74 : 118,
            child: Slider(
              value: value.clamp(min, max).toDouble(),
              min: min,
              max: max,
              divisions: divisions,
              onChanged: onChanged,
              onChangeEnd: onChangedEnd,
            ),
          ),
          SettingsResetButton(onPressed: onReset),
        ],
      ),
    );
  }
}

/// 字体字重设置行 (高级文字编辑面板用): 常规/粗体 (400/700) Cupertino 分段 + 恢复默认。
class SettingsTextWeightTile extends StatelessWidget {
  final String label;
  final int value;
  final int defaultValue;
  final IconData icon;
  final ValueChanged<int> onChanged;
  final ValueChanged<int> onChangedEnd;
  final VoidCallback onReset;

  const SettingsTextWeightTile({
    super.key,
    required this.label,
    required this.value,
    required this.defaultValue,
    required this.onChanged,
    required this.onChangedEnd,
    required this.onReset,
    this.icon = Icons.format_bold_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final apple = context.appleColors;
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 20, color: apple.textSecondary),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 13.5, color: apple.textPrimary),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: isNarrow ? 8 : 14),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: isNarrow ? 108 : 132,
            child: CupertinoSlidingSegmentedControl<int>(
              groupValue: value == 700 ? 700 : 400,
              backgroundColor: apple.isDark
                  ? Colors.white.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.06),
              thumbColor: apple.isDark
                  ? const Color(0xFF3A3A40)
                  : const Color(0xFFFFFFFF),
              padding: const EdgeInsets.all(2),
              children: {
                400: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(
                    '常规',
                    style: TextStyle(
                      fontSize: 12,
                      color: value != 700
                          ? apple.textPrimary
                          : apple.textSecondary,
                    ),
                  ),
                ),
                700: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Text(
                    '粗体',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: value == 700
                          ? apple.textPrimary
                          : apple.textSecondary,
                    ),
                  ),
                ),
              },
              onValueChanged: (v) {
                if (v == null) return;
                onChanged(v);
                onChangedEnd(v);
              },
            ),
          ),
          const SizedBox(width: 4),
          SettingsResetButton(onPressed: onReset),
        ],
      ),
    );
  }
}

/// 字体颜色设置行 (高级文字编辑面板用): 色块 + 名称 + 恢复默认。
class SettingsTextColorTile extends StatelessWidget {
  final String label;
  final ColorSetting? setting;
  final Color fallback;
  final Color themeHueColor;
  final ValueChanged<ColorSetting?> onChanged;
  final VoidCallback onReset;
  final Future<void> Function(ColorSetting updated) onSave;

  const SettingsTextColorTile({
    super.key,
    required this.label,
    required this.setting,
    required this.fallback,
    required this.themeHueColor,
    required this.onChanged,
    required this.onReset,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final displayColor =
        setting?.resolve(fallback, HSVColor.fromColor(themeHueColor)) ??
            fallback;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final apple = context.appleColors;
    return ListTile(
      dense: true,
      leading: SettingsColorSwatch(color: displayColor),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: 13.5, color: apple.textPrimary),
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: isNarrow ? 8 : 14),
      subtitle: setting == null
          ? Text(
              '跟随默认',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: apple.textSecondary),
            )
          : null,
      trailing: SettingsResetButton(onPressed: onReset),
      onTap: () async {
        final result = await showDialog<ColorPickerResult>(
          context: context,
          builder: (context) => ColorPickerDialog(
            initial: setting?.color ?? fallback,
            fallbackColor: fallback,
            themeHueColor: themeHueColor,
            setting: setting,
          ),
        );
        if (result == null) return;
        final updated = result.themeHue
            ? ColorSetting(themeHue: true, sat: result.sat, val: result.val)
            : ColorSetting(color: result.color);
        onChanged(updated);
        await onSave(updated);
      },
    );
  }
}
