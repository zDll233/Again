import 'package:again/common/const.dart';
import 'package:again/pages/settings/components/settings_widgets.dart';
import 'package:again/pages/window_title_bar/move_window.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/text_settings.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 字体设置示例文字: 各文字位置共用同一文案, 设置页观感统一;
/// 时间类位置保留时间格式以贴合实际显示。
const String kFontSampleText = '示例文字';

/// 高级字体与颜色自定义二级页:
/// 收纳原有全部 9 个文字位置的字号、字重与颜色自定义 (零功能缺失),
/// 解放主设置页的视觉密度。
class AdvancedTextSettingsPage extends ConsumerStatefulWidget {
  const AdvancedTextSettingsPage({super.key});

  @override
  ConsumerState<AdvancedTextSettingsPage> createState() =>
      _AdvancedTextSettingsPageState();
}

class _AdvancedTextSettingsPageState
    extends ConsumerState<AdvancedTextSettingsPage> {
  static const _defaults = TextSettings();

  bool _loading = true;
  double _panelTextSize = _defaults.panelTextSize;
  double _panelTitleSize = _defaults.panelTitleSize;
  double _progressTextSize = _defaults.progressTextSize;
  double _lyricTitleSize = _defaults.lyricTitleSize;
  double _lyricSize = _defaults.lyricSize;
  double _lyricCurrentSize = _defaults.lyricCurrentSize;
  double _lyricPreviewSize = _defaults.lyricPreviewSize;
  double _lyricPreviewCurrentSize = _defaults.lyricPreviewCurrentSize;

  int _panelTextWeight = _defaults.panelTextWeight;
  int _panelTitleWeight = _defaults.panelTitleWeight;
  int _progressTextWeight = _defaults.progressTextWeight;
  int _lyricTitleWeight = _defaults.lyricTitleWeight;
  int _lyricWeight = _defaults.lyricWeight;
  int _lyricCurrentWeight = _defaults.lyricCurrentWeight;
  int _lyricPreviewWeight = _defaults.lyricPreviewWeight;
  int _lyricPreviewCurrentWeight = _defaults.lyricPreviewCurrentWeight;

  ColorSetting? _panelTextColor;
  ColorSetting? _panelTitleColor;
  ColorSetting? _progressTextColor;
  ColorSetting? _lyricTitleColor;
  ColorSetting? _lyricHighlightColor;
  ColorSetting? _lyricColor;
  ColorSetting? _hoverTimeColor;
  ColorSetting? _lyricPreviewHighlightColor;
  ColorSetting? _lyricPreviewColor;

  bool _showHoverTime = true;
  double _hoverTimeSize = const UiSettings().hoverTimeSize;
  int _hoverTimeWeight = const UiSettings().hoverTimeWeight;

  @override
  void initState() {
    super.initState();
    _load();
  }

  HSVColor _themeHueSource() {
    final scheme = Theme.of(context).colorScheme;
    final primaryHsv = HSVColor.fromColor(scheme.primary);
    if (primaryHsv.saturation > 0.1) return primaryHsv;
    final seed =
        ref.read(coverSeedColorProvider).valueOrNull ?? kDefaultThemeSeed;
    return HSVColor.fromColor(seed);
  }

  Future<void> _load() async {
    final config = await ref.read(configJsonProvider).read();
    final ts = TextSettings.fromConfig(config);
    final ui = UiSettings.fromConfig(config);
    if (!mounted) return;
    setState(() {
      _panelTextSize = ts.panelTextSize;
      _panelTitleSize = ts.panelTitleSize;
      _progressTextSize = ts.progressTextSize;
      _lyricTitleSize = ts.lyricTitleSize;
      _lyricSize = ts.lyricSize;
      _lyricCurrentSize = ts.lyricCurrentSize;
      _lyricPreviewSize = ts.lyricPreviewSize;
      _lyricPreviewCurrentSize = ts.lyricPreviewCurrentSize;
      _panelTextWeight = ts.panelTextWeight;
      _panelTitleWeight = ts.panelTitleWeight;
      _progressTextWeight = ts.progressTextWeight;
      _lyricTitleWeight = ts.lyricTitleWeight;
      _lyricWeight = ts.lyricWeight;
      _lyricCurrentWeight = ts.lyricCurrentWeight;
      _lyricPreviewWeight = ts.lyricPreviewWeight;
      _lyricPreviewCurrentWeight = ts.lyricPreviewCurrentWeight;
      _panelTextColor = ts.panelTextColor;
      _panelTitleColor = ts.panelTitleColor;
      _progressTextColor = ts.progressTextColor;
      _lyricTitleColor = ts.lyricTitleColor;
      _lyricHighlightColor = ts.lyricHighlightColor;
      _lyricColor = ts.lyricColor;
      _hoverTimeColor = ts.hoverTimeColor;
      _lyricPreviewHighlightColor = ts.lyricPreviewHighlightColor;
      _lyricPreviewColor = ts.lyricPreviewColor;
      _showHoverTime = ui.showHoverTime;
      _hoverTimeSize = ui.hoverTimeSize;
      _hoverTimeWeight = ui.hoverTimeWeight;
      _loading = false;
    });
  }

  Future<void> _save(Map<String, dynamic> updates) async {
    await ref
        .read(configJsonProvider)
        .mutate((config) => {...config, ...updates});
  }

  Future<void> _resetKeys(
    List<String> keys,
    VoidCallback applyLocal, {
    bool refreshUi = false,
  }) async {
    setState(applyLocal);
    await ref.read(configJsonProvider).mutate((config) {
      for (final key in keys) {
        config.remove(key);
      }
      return config;
    });
    ref.invalidate(textSettingsProvider);
    if (refreshUi) {
      ref.invalidate(uiSettingsProvider);
    }
  }

  Future<void> _resetAllTextSettings() async {
    const uiDefaults = UiSettings();
    final keysToRemove = [
      ...TextSettings.allKeys.where(
        (k) => k != 'lyricLineGap' && k != 'lyricAlign',
      ),
      'showHoverTime',
      'hoverTimeSize',
      'hoverTimeWeight',
    ];
    await _resetKeys(
      keysToRemove,
      () {
        _panelTextSize = _defaults.panelTextSize;
        _panelTitleSize = _defaults.panelTitleSize;
        _progressTextSize = _defaults.progressTextSize;
        _lyricTitleSize = _defaults.lyricTitleSize;
        _lyricSize = _defaults.lyricSize;
        _lyricCurrentSize = _defaults.lyricCurrentSize;
        _lyricPreviewSize = _defaults.lyricPreviewSize;
        _lyricPreviewCurrentSize = _defaults.lyricPreviewCurrentSize;
        _panelTextWeight = _defaults.panelTextWeight;
        _panelTitleWeight = _defaults.panelTitleWeight;
        _progressTextWeight = _defaults.progressTextWeight;
        _lyricTitleWeight = _defaults.lyricTitleWeight;
        _lyricWeight = _defaults.lyricWeight;
        _lyricCurrentWeight = _defaults.lyricCurrentWeight;
        _lyricPreviewWeight = _defaults.lyricPreviewWeight;
        _lyricPreviewCurrentWeight = _defaults.lyricPreviewCurrentWeight;
        _panelTextColor = null;
        _panelTitleColor = null;
        _progressTextColor = null;
        _lyricTitleColor = null;
        _lyricHighlightColor = null;
        _lyricColor = null;
        _hoverTimeColor = null;
        _lyricPreviewHighlightColor = null;
        _lyricPreviewColor = null;
        _showHoverTime = uiDefaults.showHoverTime;
        _hoverTimeSize = uiDefaults.hoverTimeSize;
        _hoverTimeWeight = uiDefaults.hoverTimeWeight;
      },
      refreshUi: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      backgroundColor: apple.canvas,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 48,
              child: Row(
                children: [
                  const SizedBox(width: 6),
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 17),
                    tooltip: '返回设置',
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Expanded(
                    child: MoveWindow(
                      moveOnChildWidget: true,
                      child: SizedBox.expand(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '高级字体与颜色自定义',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: apple.textPrimary,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 0.5, thickness: 0.5, color: apple.hairline),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: EdgeInsets.symmetric(
                        horizontal: isNarrow ? 16 : 32,
                        vertical: 20,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 620),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SettingsSectionTitle(title: '界面与播放器文字'),
                              SettingsCard(
                                children: [
                                  SettingsTextPositionTile(
                                    icon: Icons.format_list_bulleted_rounded,
                                    title: '列表文字',
                                    sample: kFontSampleText,
                                    sampleStyle: _panelTextStyle(),
                                    onTap: () => _editTextPosition(
                                      icon: Icons.format_list_bulleted_rounded,
                                      title: '列表文字',
                                      sample: kFontSampleText,
                                      fallback: apple.textPrimary,
                                      previewStyle: _panelTextStyle,
                                      sizeValue: () => _panelTextSize,
                                      onSizeChanged: (v) => _panelTextSize = v,
                                      sizeKey: 'panelTextSize',
                                      sizeDefault: _defaults.panelTextSize,
                                      colorValue: () => _panelTextColor,
                                      onColorChanged: (v) =>
                                          _panelTextColor = v,
                                      colorKey: 'panelTextColor',
                                      weightValue: () => _panelTextWeight,
                                      onWeightChanged: (v) =>
                                          _panelTextWeight = v,
                                      weightKey: 'panelTextWeight',
                                      weightDefault: _defaults.panelTextWeight,
                                    ),
                                  ),
                                  SettingsTextPositionTile(
                                    icon: Icons.title_rounded,
                                    title: '面板标题',
                                    sample: kFontSampleText,
                                    sampleStyle: _panelTitleStyle(),
                                    onTap: () => _editTextPosition(
                                      icon: Icons.title_rounded,
                                      title: '面板标题',
                                      sample: kFontSampleText,
                                      fallback: apple.textSecondary,
                                      previewStyle: _panelTitleStyle,
                                      sizeValue: () => _panelTitleSize,
                                      onSizeChanged: (v) => _panelTitleSize = v,
                                      sizeKey: 'panelTitleSize',
                                      sizeDefault: _defaults.panelTitleSize,
                                      colorValue: () => _panelTitleColor,
                                      onColorChanged: (v) =>
                                          _panelTitleColor = v,
                                      colorKey: 'panelTitleColor',
                                      weightValue: () => _panelTitleWeight,
                                      onWeightChanged: (v) =>
                                          _panelTitleWeight = v,
                                      weightKey: 'panelTitleWeight',
                                      weightDefault: _defaults.panelTitleWeight,
                                    ),
                                  ),
                                  SettingsTextPositionTile(
                                    icon: Icons.schedule_rounded,
                                    title: '播放器时间',
                                    sample: '00:35 / 04:20',
                                    sampleStyle: _progressTimeStyle(),
                                    onTap: () => _editTextPosition(
                                      icon: Icons.schedule_rounded,
                                      title: '播放器时间',
                                      sample: '00:35 / 04:20',
                                      fallback: apple.textSecondary,
                                      previewStyle: _progressTimeStyle,
                                      sizeValue: () => _progressTextSize,
                                      onSizeChanged: (v) =>
                                          _progressTextSize = v,
                                      sizeKey: 'progressTextSize',
                                      sizeDefault: _defaults.progressTextSize,
                                      colorValue: () => _progressTextColor,
                                      onColorChanged: (v) =>
                                          _progressTextColor = v,
                                      colorKey: 'progressTextColor',
                                      weightValue: () => _progressTextWeight,
                                      onWeightChanged: (v) =>
                                          _progressTextWeight = v,
                                      weightKey: 'progressTextWeight',
                                      weightDefault:
                                          _defaults.progressTextWeight,
                                    ),
                                  ),
                                ],
                              ),
                              const SettingsSectionTitle(title: '沉浸歌词页文字'),
                              SettingsCard(
                                children: [
                                  SettingsTextPositionTile(
                                    icon: Icons.music_note_rounded,
                                    title: '音声标题',
                                    sample: kFontSampleText,
                                    sampleStyle: _lyricTitleStyle(),
                                    onTap: () => _editTextPosition(
                                      icon: Icons.music_note_rounded,
                                      title: '音声标题',
                                      sample: kFontSampleText,
                                      fallback: apple.textPrimary,
                                      previewStyle: _lyricTitleStyle,
                                      sizeValue: () => _lyricTitleSize,
                                      onSizeChanged: (v) => _lyricTitleSize = v,
                                      sizeKey: 'lyricTitleSize',
                                      sizeDefault: _defaults.lyricTitleSize,
                                      colorValue: () => _lyricTitleColor,
                                      onColorChanged: (v) =>
                                          _lyricTitleColor = v,
                                      colorKey: 'lyricTitleColor',
                                      weightValue: () => _lyricTitleWeight,
                                      onWeightChanged: (v) =>
                                          _lyricTitleWeight = v,
                                      weightKey: 'lyricTitleWeight',
                                      weightDefault: _defaults.lyricTitleWeight,
                                    ),
                                  ),
                                  SettingsTextPositionTile(
                                    icon: Icons.graphic_eq_rounded,
                                    title: '歌词当前行',
                                    sample: kFontSampleText,
                                    sampleStyle: _lyricCurrentStyle(),
                                    onTap: () => _editTextPosition(
                                      icon: Icons.graphic_eq_rounded,
                                      title: '歌词当前行',
                                      sample: kFontSampleText,
                                      fallback: scheme.primary,
                                      previewStyle: _lyricCurrentStyle,
                                      sizeValue: () => _lyricCurrentSize,
                                      onSizeChanged: (v) =>
                                          _lyricCurrentSize = v,
                                      sizeKey: 'lyricCurrentSize',
                                      sizeDefault: _defaults.lyricCurrentSize,
                                      sizeMin: 12,
                                      sizeMax: 36,
                                      colorValue: () => _lyricHighlightColor,
                                      onColorChanged: (v) =>
                                          _lyricHighlightColor = v,
                                      colorKey: 'lyricHighlightColor',
                                      weightValue: () => _lyricCurrentWeight,
                                      onWeightChanged: (v) =>
                                          _lyricCurrentWeight = v,
                                      weightKey: 'lyricCurrentWeight',
                                      weightDefault:
                                          _defaults.lyricCurrentWeight,
                                    ),
                                  ),
                                  SettingsTextPositionTile(
                                    icon: Icons.notes_rounded,
                                    title: '歌词其他行',
                                    sample: kFontSampleText,
                                    sampleStyle: _lyricOtherStyle(),
                                    onTap: () => _editTextPosition(
                                      icon: Icons.notes_rounded,
                                      title: '歌词其他行',
                                      sample: kFontSampleText,
                                      fallback: apple.textPrimary
                                          .withValues(alpha: 0.36),
                                      previewStyle: _lyricOtherStyle,
                                      sizeValue: () => _lyricSize,
                                      onSizeChanged: (v) => _lyricSize = v,
                                      sizeKey: 'lyricSize',
                                      sizeDefault: _defaults.lyricSize,
                                      colorValue: () => _lyricColor,
                                      onColorChanged: (v) => _lyricColor = v,
                                      colorKey: 'lyricColor',
                                      weightValue: () => _lyricWeight,
                                      onWeightChanged: (v) => _lyricWeight = v,
                                      weightKey: 'lyricWeight',
                                      weightDefault: _defaults.lyricWeight,
                                    ),
                                  ),
                                  SettingsTextPositionTile(
                                    icon: Icons.timer_outlined,
                                    title: '歌词起始时间',
                                    sample: '00:35',
                                    sampleStyle: _hoverTimeStyle(),
                                    onTap: _editHoverTime,
                                  ),
                                ],
                              ),
                              const SettingsSectionTitle(title: '窄屏封面歌词预览'),
                              SettingsCard(
                                resetLabel: '恢复全部文字默认',
                                onReset: _resetAllTextSettings,
                                children: [
                                  SettingsTextPositionTile(
                                    icon: Icons.album_rounded,
                                    title: '封面歌词当前行',
                                    sample: kFontSampleText,
                                    sampleStyle: _coverCurrentStyle(),
                                    onTap: () => _editTextPosition(
                                      icon: Icons.album_rounded,
                                      title: '封面歌词当前行',
                                      sample: kFontSampleText,
                                      fallback: scheme.primary,
                                      previewStyle: _coverCurrentStyle,
                                      sizeValue: () => _lyricPreviewCurrentSize,
                                      onSizeChanged: (v) =>
                                          _lyricPreviewCurrentSize = v,
                                      sizeKey: 'lyricPreviewCurrentSize',
                                      sizeDefault:
                                          _defaults.lyricPreviewCurrentSize,
                                      sizeMin: 10,
                                      sizeMax: 24,
                                      colorValue: () =>
                                          _lyricPreviewHighlightColor,
                                      onColorChanged: (v) =>
                                          _lyricPreviewHighlightColor = v,
                                      colorKey: 'lyricPreviewHighlightColor',
                                      weightValue: () =>
                                          _lyricPreviewCurrentWeight,
                                      onWeightChanged: (v) =>
                                          _lyricPreviewCurrentWeight = v,
                                      weightKey: 'lyricPreviewCurrentWeight',
                                      weightDefault:
                                          _defaults.lyricPreviewCurrentWeight,
                                    ),
                                  ),
                                  SettingsTextPositionTile(
                                    icon: Icons.album_outlined,
                                    title: '封面歌词其他行',
                                    sample: kFontSampleText,
                                    sampleStyle: _coverOtherStyle(),
                                    onTap: () => _editTextPosition(
                                      icon: Icons.album_outlined,
                                      title: '封面歌词其他行',
                                      sample: kFontSampleText,
                                      fallback: apple.textPrimary
                                          .withValues(alpha: 0.36),
                                      previewStyle: _coverOtherStyle,
                                      sizeValue: () => _lyricPreviewSize,
                                      onSizeChanged: (v) =>
                                          _lyricPreviewSize = v,
                                      sizeKey: 'lyricPreviewSize',
                                      sizeDefault: _defaults.lyricPreviewSize,
                                      sizeMin: 10,
                                      sizeMax: 24,
                                      colorValue: () => _lyricPreviewColor,
                                      onColorChanged: (v) =>
                                          _lyricPreviewColor = v,
                                      colorKey: 'lyricPreviewColor',
                                      weightValue: () => _lyricPreviewWeight,
                                      onWeightChanged: (v) =>
                                          _lyricPreviewWeight = v,
                                      weightKey: 'lyricPreviewWeight',
                                      weightDefault:
                                          _defaults.lyricPreviewWeight,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  TextStyle _panelTextStyle() {
    final apple = context.appleColors;
    return TextStyle(
      fontSize: _panelTextSize,
      fontWeight: fontWeightFor(_panelTextWeight),
      color: _panelTextColor?.resolve(apple.textPrimary, _themeHueSource()) ??
          apple.textPrimary,
    );
  }

  TextStyle _panelTitleStyle() {
    final apple = context.appleColors;
    return TextStyle(
      fontSize: _panelTitleSize,
      fontWeight: fontWeightFor(_panelTitleWeight),
      color:
          _panelTitleColor?.resolve(apple.textSecondary, _themeHueSource()) ??
              apple.textSecondary,
    );
  }

  TextStyle _progressTimeStyle() {
    final apple = context.appleColors;
    return TextStyle(
      fontSize: _progressTextSize,
      fontWeight: fontWeightFor(_progressTextWeight),
      fontFeatures: const [FontFeature.tabularFigures()],
      color: _progressTextColor?.resolve(
            apple.textSecondary,
            _themeHueSource(),
          ) ??
          apple.textSecondary,
    );
  }

  TextStyle _lyricTitleStyle() {
    final apple = context.appleColors;
    return TextStyle(
      fontSize: _lyricTitleSize,
      fontWeight: fontWeightFor(_lyricTitleWeight),
      color: _lyricTitleColor?.resolve(apple.textPrimary, _themeHueSource()) ??
          apple.textPrimary,
    );
  }

  TextStyle _lyricCurrentStyle() {
    final scheme = Theme.of(context).colorScheme;
    return TextStyle(
      fontSize: _lyricCurrentSize,
      fontWeight: fontWeightFor(_lyricCurrentWeight),
      color:
          _lyricHighlightColor?.resolve(scheme.primary, _themeHueSource()) ??
              scheme.primary,
    );
  }

  TextStyle _lyricOtherStyle() {
    final fallback = context.appleColors.textPrimary.withValues(alpha: 0.36);
    return TextStyle(
      fontSize: _lyricSize,
      fontWeight: fontWeightFor(_lyricWeight),
      color: _lyricColor?.resolve(fallback, _themeHueSource()) ?? fallback,
    );
  }

  TextStyle _hoverTimeStyle() {
    final fallback = context.appleColors.textSecondary;
    return TextStyle(
      fontSize: _hoverTimeSize,
      fontWeight: fontWeightFor(_hoverTimeWeight),
      fontFeatures: const [FontFeature.tabularFigures()],
      color: _hoverTimeColor?.resolve(fallback, _themeHueSource()) ?? fallback,
    );
  }

  TextStyle _coverCurrentStyle() {
    final scheme = Theme.of(context).colorScheme;
    return TextStyle(
      fontSize: _lyricPreviewCurrentSize,
      fontWeight: fontWeightFor(_lyricPreviewCurrentWeight),
      color: _lyricPreviewHighlightColor?.resolve(
            scheme.primary,
            _themeHueSource(),
          ) ??
          scheme.primary,
    );
  }

  TextStyle _coverOtherStyle() {
    final fallback = context.appleColors.textPrimary.withValues(alpha: 0.36);
    return TextStyle(
      fontSize: _lyricPreviewSize,
      fontWeight: fontWeightFor(_lyricPreviewWeight),
      color:
          _lyricPreviewColor?.resolve(fallback, _themeHueSource()) ?? fallback,
    );
  }

  Future<void> _editTextPosition({
    required IconData icon,
    required String title,
    required String sample,
    required Color fallback,
    required TextStyle Function() previewStyle,
    required double Function() sizeValue,
    required ValueChanged<double> onSizeChanged,
    required String sizeKey,
    required double sizeDefault,
    double sizeMin = 10,
    double sizeMax = 30,
    required ColorSetting? Function() colorValue,
    required ValueChanged<ColorSetting?> onColorChanged,
    required String colorKey,
    required int Function() weightValue,
    required ValueChanged<int> onWeightChanged,
    required String weightKey,
    required int weightDefault,
  }) async {
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final panelWidth = isNarrow
        ? (MediaQuery.sizeOf(context).width - 80).clamp(240.0, 420.0)
        : 420.0;
    final apple = context.appleColors;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setInner) {
          void refresh() => setInner(() {});
          return AlertDialog(
            insetPadding: isNarrow
                ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
                : null,
            title: Row(
              children: [
                Icon(icon, size: 19, color: apple.textSecondary),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: apple.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: panelWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: apple.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: apple.hairline, width: 0.5),
                    ),
                    child: Text(
                      sample,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: previewStyle(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildColorTile(
                    '颜色',
                    colorValue(),
                    colorKey,
                    fallback,
                    onColorChanged,
                    onRefresh: refresh,
                  ),
                  _buildSizeTile(
                    '字号',
                    sizeValue(),
                    sizeKey,
                    sizeDefault,
                    onSizeChanged,
                    min: sizeMin,
                    max: sizeMax,
                    onRefresh: refresh,
                  ),
                  _buildWeightTile(
                    '字重',
                    weightValue(),
                    weightKey,
                    weightDefault,
                    onWeightChanged,
                    onRefresh: refresh,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Future<void> _editHoverTime() async {
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final panelWidth = isNarrow
        ? (MediaQuery.sizeOf(context).width - 80).clamp(240.0, 420.0)
        : 420.0;
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setInner) {
          void refresh() => setInner(() {});
          return AlertDialog(
            insetPadding: isNarrow
                ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
                : null,
            title: Text(
              '歌词起始时间',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: apple.textPrimary,
              ),
            ),
            content: SizedBox(
              width: panelWidth,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: apple.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: apple.hairline, width: 0.5),
                    ),
                    child: Text(
                      '00:35',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _hoverTimeStyle(),
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    dense: true,
                    leading: Icon(
                      Icons.timer_outlined,
                      size: 20,
                      color: apple.textSecondary,
                    ),
                    title: Text(
                      '显示歌词起始时间',
                      style: TextStyle(fontSize: 13.5, color: apple.textPrimary),
                    ),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: isNarrow ? 8 : 14),
                    trailing: Transform.scale(
                      scale: 0.82,
                      alignment: Alignment.centerRight,
                      child: CupertinoSwitch(
                        value: _showHoverTime,
                        activeTrackColor: scheme.primary,
                        onChanged: (value) async {
                          setState(() => _showHoverTime = value);
                          await _save({'showHoverTime': value});
                          ref.invalidate(uiSettingsProvider);
                          refresh();
                        },
                      ),
                    ),
                  ),
                  if (_showHoverTime) ...[
                    _buildColorTile(
                      '颜色',
                      _hoverTimeColor,
                      'hoverTimeColor',
                      apple.textSecondary,
                      (v) => _hoverTimeColor = v,
                      onRefresh: refresh,
                    ),
                    _buildSizeTile(
                      '歌词起始时间字号',
                      _hoverTimeSize,
                      'hoverTimeSize',
                      14,
                      (v) => _hoverTimeSize = v,
                      icon: Icons.timer_outlined,
                      min: 10,
                      max: 24,
                      refreshAppearance: true,
                      onRefresh: refresh,
                    ),
                    _buildWeightTile(
                      '字重',
                      _hoverTimeWeight,
                      'hoverTimeWeight',
                      400,
                      (v) => _hoverTimeWeight = v,
                      refreshAppearance: true,
                      onRefresh: refresh,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSizeTile(
    String label,
    double value,
    String key,
    double defaultValue,
    ValueChanged<double> onChanged, {
    IconData icon = Icons.format_size_rounded,
    double min = 10,
    double max = 30,
    bool refreshAppearance = false,
    VoidCallback? onRefresh,
  }) {
    return SettingsTextSizeTile(
      label: label,
      value: value,
      defaultValue: defaultValue,
      icon: icon,
      min: min,
      max: max,
      onChanged: (v) {
        setState(() => onChanged(v));
        onRefresh?.call();
      },
      onChangedEnd: (v) async {
        await _save({key: v.round()});
        if (refreshAppearance) {
          ref.invalidate(uiSettingsProvider);
        } else {
          ref.invalidate(textSettingsProvider);
        }
        onRefresh?.call();
      },
      onReset: () {
        _resetKeys(
          [key],
          () => onChanged(defaultValue),
          refreshUi: refreshAppearance,
        );
        onRefresh?.call();
      },
    );
  }

  Widget _buildWeightTile(
    String label,
    int value,
    String key,
    int defaultValue,
    ValueChanged<int> onChanged, {
    VoidCallback? onRefresh,
    bool refreshAppearance = false,
  }) {
    return SettingsTextWeightTile(
      label: label,
      value: value,
      defaultValue: defaultValue,
      onChanged: (v) {
        setState(() => onChanged(v));
        onRefresh?.call();
      },
      onChangedEnd: (v) async {
        await _save({key: v});
        if (refreshAppearance) {
          ref.invalidate(uiSettingsProvider);
        } else {
          ref.invalidate(textSettingsProvider);
        }
        onRefresh?.call();
      },
      onReset: () {
        _resetKeys(
          [key],
          () => onChanged(defaultValue),
          refreshUi: refreshAppearance,
        );
        onRefresh?.call();
      },
    );
  }

  Widget _buildColorTile(
    String label,
    ColorSetting? setting,
    String baseKey,
    Color fallback,
    ValueChanged<ColorSetting?> onChanged, {
    VoidCallback? onRefresh,
  }) {
    final themeHueSource = _themeHueSource();
    return SettingsTextColorTile(
      label: label,
      setting: setting,
      fallback: fallback,
      themeHueColor: themeHueSource.toColor(),
      onChanged: (v) {
        setState(() => onChanged(v));
        onRefresh?.call();
      },
      onReset: () {
        _resetKeys(ColorSetting.keys(baseKey), () => onChanged(null));
        onRefresh?.call();
      },
      onSave: (updated) async {
        await ref.read(configJsonProvider).mutate((config) {
          for (final key in ColorSetting.keys(baseKey)) {
            config.remove(key);
          }
          return {...config, ...updated.toConfig(baseKey)};
        });
        ref.invalidate(textSettingsProvider);
        onRefresh?.call();
      },
    );
  }
}
