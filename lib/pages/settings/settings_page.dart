import 'dart:io';

import 'package:again/common/const.dart';
import 'package:again/pages/settings/components/color_picker_dialog.dart';
import 'package:again/pages/settings/components/settings_widgets.dart';
import 'package:again/pages/settings/sections/advanced_text_settings_page.dart';
import 'package:again/pages/window_title_bar/move_window.dart';
import 'package:again/services/audio/audio_providers.dart';
import 'package:again/services/database/database_providers.dart';
import 'package:again/services/storage_permission.dart';
import 'package:again/services/ui/presentation/filter/sort_oder/sort_order_state.dart';
import 'package:again/services/ui/presentation/voice_item/voice_item_state.dart';
import 'package:again/services/ui/theme/apple_tokens.dart';
import 'package:again/services/ui/theme/text_settings.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:again/services/updater/update_checker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

export 'package:again/pages/settings/sections/advanced_text_settings_page.dart'
    show kFontSampleText;

/// 设置页导航分组 (宽屏 macOS System Settings 左侧栏 / 窄屏 iOS 分组列表共用)。
enum SettingsSection {
  appearance,
  library,
  audio,
  lyrics,
  window,
  about,
}

class _SectionMeta {
  const _SectionMeta({
    required this.section,
    required this.title,
    required this.icon,
    required this.badgeColor,
  });

  final SettingsSection section;
  final String title;
  final IconData icon;
  final Color badgeColor;
}

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  static const _textDefaults = TextSettings();
  static const _uiDefaults = UiSettings();

  SettingsSection _selectedSection = SettingsSection.appearance;
  bool _loading = true;

  // 外观与主题
  String _themeMode = kDefaultThemeMode;
  Color _themeSeedColor = kDefaultThemeSeed;
  String _windowEffect = WINDOW_EFFECT_ACRYLIC;
  String _listDensity = _uiDefaults.listDensity;

  // 媒体库与列表
  String _voiceWorkRoot = '';
  bool _searchEnabled = kDefaultSearchEnabled;
  bool _searchFilter = true;
  bool _searchWorks = true;
  bool _searchTracks = true;

  // 播放与音频
  bool _showSliderThumb = _uiDefaults.showSliderThumb;
  double _sliderThickness = UiSettings.defaultSliderThickness;
  double _sliderThumbSize = _uiDefaults.sliderThumbSize;

  // 歌词显示
  String _lyricAlign = _textDefaults.lyricAlign;
  double _lyricLineGap = _textDefaults.lyricLineGap;
  int _lyricScrollBackSeconds = UiSettings.defaultLyricScrollBackSeconds;
  bool _showHoverTime = _uiDefaults.showHoverTime;
  bool _coverTilt = _uiDefaults.coverTilt;
  bool _coverReflection = _uiDefaults.coverReflection;
  bool _showCoverLyric = _uiDefaults.showCoverLyric;

  // 窗口与系统 (Windows)
  bool _closeToTray = kDefaultCloseToTray;
  bool _rememberWindowPos = kDefaultRememberWindowPos;
  bool _rememberWindowSize = kDefaultRememberWindowSize;

  List<_SectionMeta> get _sections => [
        const _SectionMeta(
          section: SettingsSection.appearance,
          title: '外观与主题',
          icon: Icons.palette_rounded,
          badgeColor: Color(0xFFFA2D48),
        ),
        const _SectionMeta(
          section: SettingsSection.library,
          title: '媒体库与列表',
          icon: Icons.library_music_rounded,
          badgeColor: Color(0xFFFF9F0A),
        ),
        const _SectionMeta(
          section: SettingsSection.audio,
          title: '播放与音频',
          icon: Icons.headphones_rounded,
          badgeColor: Color(0xFFBF5AF2),
        ),
        const _SectionMeta(
          section: SettingsSection.lyrics,
          title: '歌词显示',
          icon: Icons.lyrics_rounded,
          badgeColor: Color(0xFF0A84FF),
        ),
        if (Platform.isWindows)
          const _SectionMeta(
            section: SettingsSection.window,
            title: '窗口与系统',
            icon: Icons.desktop_windows_rounded,
            badgeColor: Color(0xFF5E5CE6),
          ),
        const _SectionMeta(
          section: SettingsSection.about,
          title: '关于与更新',
          icon: Icons.info_outline_rounded,
          badgeColor: Color(0xFF8E8E93),
        ),
      ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final config = await ref.read(configJsonProvider).read();
    final ts = TextSettings.fromConfig(config);
    final ui = UiSettings.fromConfig(config);
    if (!mounted) return;
    setState(() {
      _themeMode = resolveThemeModeKey(config);
      _themeSeedColor =
          parseHexColor(resolveThemeSeedHex(config)) ?? kDefaultThemeSeed;
      _windowEffect = resolveWindowEffect(config);
      _listDensity = ui.listDensity;

      _voiceWorkRoot = config['voiceWorkRoot'] ?? '';
      _searchEnabled = config['searchEnabled'] == true;
      _searchFilter = config['searchFilter'] != false;
      _searchWorks = config['searchWorks'] != false;
      _searchTracks = config['searchTracks'] != false;

      _showSliderThumb = ui.showSliderThumb;
      _sliderThickness = ui.sliderThickness;
      _sliderThumbSize = ui.sliderThumbSize;

      _lyricAlign = ts.lyricAlign;
      _lyricLineGap = ts.lyricLineGap;
      _lyricScrollBackSeconds = ui.lyricScrollBackSeconds;
      _showHoverTime = ui.showHoverTime;
      _coverTilt = ui.coverTilt;
      _coverReflection = ui.coverReflection;
      _showCoverLyric = ui.showCoverLyric;

      _closeToTray = config['closeToTray'] ?? kDefaultCloseToTray;
      _rememberWindowPos =
          config['rememberWindowPos'] ?? kDefaultRememberWindowPos;
      _rememberWindowSize =
          config['rememberWindowSize'] ?? kDefaultRememberWindowSize;
      _loading = false;
    });
  }

  Future<void> _save(Map<String, dynamic> updates) async {
    await ref
        .read(configJsonProvider)
        .mutate((config) => {...config, ...updates});
  }

  Future<void> _removeKeys(List<String> keys) async {
    await ref.read(configJsonProvider).mutate((config) {
      for (final key in keys) {
        config.remove(key);
      }
      return config;
    });
  }

  String _toHex(Color color) =>
      '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';

  bool _isEffectiveDark(String modeKey) {
    switch (modeKey) {
      case kThemeModeLight:
        return false;
      case kThemeModeSystem:
        return MediaQuery.platformBrightnessOf(context) == Brightness.dark;
      case kThemeModeDark:
      default:
        return true;
    }
  }

  // ---------------------------------------------------------------------------
  // 操作回调: 主题 / 强调色 / 窗口效果 / 根目录 / 各分区恢复默认 / 更新 / 全重置
  // ---------------------------------------------------------------------------

  Future<void> _onThemeModeChanged(String value) async {
    setState(() => _themeMode = value);
    await _save({'themeMode': value});
    ref.invalidate(themeModeProvider);
    // Windows 不透明模式下同步刷新底层窗口实色, 避免浅/深切换残留旧背景色
    if (Platform.isWindows && _windowEffect == WINDOW_EFFECT_OPAQUE) {
      await ref
          .read(uiServiceProvider)
          .applyWindowEffect(_windowEffect, isDark: _isEffectiveDark(value));
    }
  }

  Future<void> _onAccentChanged(Color color, {String? hex}) async {
    setState(() => _themeSeedColor = color);
    await _save({'themeSeedColor': hex ?? _toHex(color)});
    ref.invalidate(coverSeedColorProvider);
  }

  Future<void> _openCustomAccentPicker() async {
    final result = await showDialog<ColorPickerResult>(
      context: context,
      builder: (context) => ColorPickerDialog(
        initial: _themeSeedColor,
        fallbackColor: kDefaultThemeSeed,
      ),
    );
    if (result == null) return;
    await _onAccentChanged(result.color);
  }

  Future<void> _onWindowEffectChanged(String value) async {
    setState(() => _windowEffect = value);
    await _save({'windowEffect': value});
    ref.invalidate(windowEffectProvider);
    await ref
        .read(uiServiceProvider)
        .applyWindowEffect(value, isDark: _isEffectiveDark(_themeMode));
  }

  Future<void> _resetAppearanceSection() async {
    setState(() {
      _themeMode = kDefaultThemeMode;
      _themeSeedColor = kDefaultThemeSeed;
      _windowEffect = WINDOW_EFFECT_ACRYLIC;
      _listDensity = _uiDefaults.listDensity;
    });
    ref
        .read(worksViewModeProvider.notifier)
        .setMode(kDefaultWorksViewMode, persist: false);
    await _removeKeys([
      'themeMode',
      'themeSeedColor',
      if (Platform.isWindows) 'windowEffect',
      'worksViewMode',
      'listDensity',
    ]);
    ref.invalidate(themeModeProvider);
    ref.invalidate(coverSeedColorProvider);
    ref.invalidate(windowEffectProvider);
    ref.invalidate(uiSettingsProvider);
    if (Platform.isWindows) {
      await ref
          .read(uiServiceProvider)
          .applyWindowEffect(_windowEffect, isDark: true);
    }
  }

  Future<void> _resetLibrarySection() async {
    setState(() {
      _searchEnabled = kDefaultSearchEnabled;
      _searchFilter = true;
      _searchWorks = true;
      _searchTracks = true;
    });
    await _removeKeys([
      'searchEnabled',
      'searchFilter',
      'searchWorks',
      'searchTracks',
    ]);
    ref.invalidate(searchEnabledProvider);
    ref.invalidate(searchFilterEnabledProvider);
    ref.invalidate(searchWorksEnabledProvider);
    ref.invalidate(searchTracksEnabledProvider);
  }

  Future<void> _resetAudioSection() async {
    setState(() {
      _showSliderThumb = _uiDefaults.showSliderThumb;
      _sliderThumbSize = _uiDefaults.sliderThumbSize;
      _sliderThickness = UiSettings.defaultSliderThickness;
    });
    ref.read(audioProvider.notifier).setChannelSwap(false, persist: false);
    await _removeKeys([
      'channelSwap',
      'showSliderThumb',
      'sliderThumbSize',
      'sliderThickness',
    ]);
    ref.invalidate(uiSettingsProvider);
  }

  Future<void> _resetLyricsSection() async {
    setState(() {
      _lyricAlign = _textDefaults.lyricAlign;
      _lyricLineGap = _textDefaults.lyricLineGap;
      _lyricScrollBackSeconds = UiSettings.defaultLyricScrollBackSeconds;
      _showHoverTime = _uiDefaults.showHoverTime;
      _coverTilt = _uiDefaults.coverTilt;
      _coverReflection = _uiDefaults.coverReflection;
      _showCoverLyric = _uiDefaults.showCoverLyric;
    });
    await _removeKeys([
      'lyricAlign',
      'lyricLineGap',
      'lyricScrollBackSeconds',
      'showHoverTime',
      'coverTilt',
      'coverReflection',
      'showCoverLyric',
    ]);
    ref.invalidate(textSettingsProvider);
    ref.invalidate(uiSettingsProvider);
  }

  Future<void> _resetWindowSection() async {
    setState(() {
      _closeToTray = kDefaultCloseToTray;
      _rememberWindowPos = kDefaultRememberWindowPos;
      _rememberWindowSize = kDefaultRememberWindowSize;
    });
    await _removeKeys([
      'closeToTray',
      'rememberWindowPos',
      'rememberWindowSize',
    ]);
  }

  Future<void> _changeRootDir() async {
    if (Platform.isAndroid && !await hasExternalStorageAccess()) {
      final granted = await requestExternalStorageAccess();
      if (!granted && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('需要"所有文件访问"权限才能选择音声根目录')),
        );
        return;
      }
    }
    final selectedDirPath = await FilePicker.getDirectoryPath(
      dialogTitle: '请选择音声作品根目录',
      lockParentWindow: true,
    );
    if (selectedDirPath == null) return;
    setState(() => _voiceWorkRoot = selectedDirPath);
    await ref.read(dbNotifierProvider).setRootDirectory(selectedDirPath);
  }

  Future<void> _openAdvancedTextSettings() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AdvancedTextSettingsPage()),
    );
    if (mounted) {
      await _load();
    }
  }

  /// 检查更新: 查询 GitHub 最新 Release, 有新版本时下载并更新。
  /// Windows: 下载 zip 覆盖式更新; Android: 下载 APK 唤起系统安装器。
  Future<void> _checkUpdate() async {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('正在检查更新…')),
    );
    final result = await checkForUpdate();
    if (!mounted) return;
    if (result == null) {
      final open = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('检查更新失败'),
          content: const Text('无法获取最新版本信息, 请检查网络。\n'
              '是否打开 GitHub Release 页面查看最新版本?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('打开 Release 页面'),
            ),
          ],
        ),
      );
      if (open == true && mounted) {
        try {
          await openUrl(kReleasesUrl);
        } catch (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('打开浏览器失败, 请手动访问 GitHub')),
          );
        }
      }
      return;
    }
    if (!result.hasUpdate || result.assetUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已是最新版本 ($kAppVersion)')),
      );
      return;
    }

    final download = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('发现新版本'),
        content: Text('最新版本: ${result.latestTag}\n'
            '当前版本: $kAppVersion\n\n是否下载并更新?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('下载更新'),
          ),
        ],
      ),
    );
    if (download != true || !mounted) return;

    final progress = ValueNotifier<double>(0);
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('正在下载更新…'),
        content: ValueListenableBuilder<double>(
          valueListenable: progress,
          builder: (_, value, __) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(value: value),
              const SizedBox(height: 10),
              Text(
                '${(value * 100).toStringAsFixed(0)}%',
                style: const TextStyle(
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final assetPath = await downloadUpdateAsset(
      result.assetUrl!,
      onProgress: (received, total) {
        progress.value = total > 0 ? received / total : 0;
      },
    );
    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop();
    }
    if (assetPath == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('下载失败, 请稍后重试')),
      );
      return;
    }

    if (!mounted) return;
    if (Platform.isAndroid) {
      final install = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('更新已下载'),
          content: const Text('将打开系统安装器完成安装, 安装后覆盖当前版本。\n'
              '若无法安装, 请在系统设置中允许本应用"安装未知应用"。'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('稍后'),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('立即安装'),
            ),
          ],
        ),
      );
      if (install == true) {
        try {
          await applyUpdateAndroid(assetPath);
        } catch (_) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('打开安装器失败, 请到设置开启"安装未知应用"')),
          );
        }
      }
      return;
    }

    final apply = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('更新已下载'),
        content: const Text('应用将关闭并自动完成更新, 确定现在更新吗?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('稍后'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('立即更新'),
          ),
        ],
      ),
    );
    if (apply == true) {
      await applyUpdate(assetPath);
    }
  }

  /// 重置所有设置: 保留音声根目录, 清空其余全部设置并刷新 provider。
  Future<void> _resetAllSettings() async {
    final scheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('重置所有设置'),
        content: const Text('将恢复所有设置的默认值（包括外观主题、强调色、高级文字样式与窗口效果），音声根目录不受影响。确定继续吗?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('取消'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: scheme.error),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('重置'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final config = await ref.read(configJsonProvider).read();
    final voiceWorkRoot = config['voiceWorkRoot'] is String &&
            (config['voiceWorkRoot'] as String).isNotEmpty
        ? config['voiceWorkRoot'] as String
        : _voiceWorkRoot;

    setState(() {
      _themeMode = kDefaultThemeMode;
      _themeSeedColor = kDefaultThemeSeed;
      _windowEffect = WINDOW_EFFECT_ACRYLIC;
      _listDensity = _uiDefaults.listDensity;
      _searchEnabled = kDefaultSearchEnabled;
      _searchFilter = true;
      _searchWorks = true;
      _searchTracks = true;
      _showSliderThumb = _uiDefaults.showSliderThumb;
      _sliderThickness = UiSettings.defaultSliderThickness;
      _sliderThumbSize = _uiDefaults.sliderThumbSize;
      _lyricAlign = _textDefaults.lyricAlign;
      _lyricLineGap = _textDefaults.lyricLineGap;
      _lyricScrollBackSeconds = UiSettings.defaultLyricScrollBackSeconds;
      _showHoverTime = _uiDefaults.showHoverTime;
      _coverTilt = _uiDefaults.coverTilt;
      _coverReflection = _uiDefaults.coverReflection;
      _showCoverLyric = _uiDefaults.showCoverLyric;
      _closeToTray = kDefaultCloseToTray;
      _rememberWindowPos = kDefaultRememberWindowPos;
      _rememberWindowSize = kDefaultRememberWindowSize;
    });

    ref
        .read(worksViewModeProvider.notifier)
        .setMode(kDefaultWorksViewMode, persist: false);
    ref.read(audioProvider.notifier).setChannelSwap(false, persist: false);
    await ref
        .read(sortOrderProvider.notifier)
        .setSortOrder(SortOrder.byTitleAsc);
    ref.read(voiceItemProvider.notifier).setSortOrder(VoiceItemSort.titleAsc);
    await ref.read(configJsonProvider).write({'voiceWorkRoot': voiceWorkRoot});

    ref.invalidate(themeModeProvider);
    ref.invalidate(coverSeedColorProvider);
    ref.invalidate(textSettingsProvider);
    ref.invalidate(windowEffectProvider);
    ref.invalidate(uiSettingsProvider);
    ref.invalidate(searchEnabledProvider);
    ref.invalidate(searchFilterEnabledProvider);
    ref.invalidate(searchWorksEnabledProvider);
    ref.invalidate(searchTracksEnabledProvider);
    await ref
        .read(uiServiceProvider)
        .applyWindowEffect(_windowEffect, isDark: true);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已重置所有设置')),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 主构建: 宽屏 macOS 双栏 System Settings / 窄屏 iOS 分组圆角列表
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    final isNarrow = MediaQuery.sizeOf(context).width < 600;
    final sections = _sections;

    // 平台切换或窗口缩放后确保选中项合法
    if (!sections.any((m) => m.section == _selectedSection)) {
      _selectedSection = SettingsSection.appearance;
    }

    return Scaffold(
      backgroundColor: apple.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context, apple, isNarrow),
            Divider(height: 0.5, thickness: 0.5, color: apple.hairline),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : (isNarrow
                      ? _buildNarrowBody(context)
                      : _buildWideBody(context, apple, sections)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    AppleColors apple,
    bool isNarrow,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isNarrow ? apple.canvas : apple.sidebar,
      ),
      child: SizedBox(
        height: 48,
        child: Row(
          children: [
            const SizedBox(width: 6),
            IconButton(
              key: const Key('settings_back_button'),
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 17),
              tooltip: '返回',
              style: IconButton.styleFrom(
                foregroundColor: apple.textPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: MoveWindow(
                moveOnChildWidget: true,
                child: SizedBox.expand(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '设置',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: apple.textPrimary,
                        letterSpacing: -0.2,
                      ),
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

  /// 宽屏桌面: macOS System Settings 双栏架构 (左 212px 导航 + 右居中 620px 内容)。
  Widget _buildWideBody(
    BuildContext context,
    AppleColors apple,
    List<_SectionMeta> sections,
  ) {
    final currentMeta =
        sections.firstWhere((m) => m.section == _selectedSection);
    return Row(
      children: [
        Container(
          width: 212,
          decoration: BoxDecoration(
            color: apple.sidebar,
            border: Border(
              right: BorderSide(color: apple.hairline, width: 0.5),
            ),
          ),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 16),
            children: [
              for (final meta in sections)
                _SidebarNavTile(
                  key: Key('settings_nav_${meta.section.name}'),
                  meta: meta,
                  selected: meta.section == _selectedSection,
                  onTap: () => setState(() => _selectedSection = meta.section),
                ),
            ],
          ),
        ),
        Expanded(
          child: ColoredBox(
            color: apple.canvas,
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 620),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 16),
                        child: Text(
                          currentMeta.title,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: apple.textPrimary,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      ..._buildSectionContent(context, _selectedSection),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// 窄屏移动端: iOS 分组圆角列表 (Grouped Inset List)。
  Widget _buildNarrowBody(BuildContext context) {
    final sections = _sections;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        for (final meta in sections) ...[
          SettingsSectionTitle(title: meta.title),
          ..._buildSectionContent(context, meta.section),
        ],
      ],
    );
  }

  List<Widget> _buildSectionContent(
    BuildContext context,
    SettingsSection section,
  ) {
    switch (section) {
      case SettingsSection.appearance:
        return _buildAppearanceSection(context);
      case SettingsSection.library:
        return _buildLibrarySection();
      case SettingsSection.audio:
        return _buildAudioSection();
      case SettingsSection.lyrics:
        return _buildLyricsSection();
      case SettingsSection.window:
        return _buildWindowSection();
      case SettingsSection.about:
        return _buildAboutSection(context);
    }
  }

  // ---------------------------------------------------------------------------
  // 1. 外观与主题 (首屏颜值担当)
  // ---------------------------------------------------------------------------

  List<Widget> _buildAppearanceSection(BuildContext context) {
    final worksViewMode = ref.watch(worksViewModeProvider);

    return [
      SettingsCard(
        dividerIndent: 16,
        onReset: _resetAppearanceSection,
        children: [
          SettingsSegmentedRow<String>(
            key: const Key('settings_theme_mode'),
            icon: Icons.brightness_6_rounded,
            title: '主题外观',
            groupValue: _themeMode,
            stackOnNarrow: true,
            children: const {
              kThemeModeDark: '深色',
              kThemeModeLight: '浅色',
              kThemeModeSystem: '跟随系统',
            },
            onValueChanged: _onThemeModeChanged,
          ),
          _buildAccentColorRow(context),
          if (Platform.isWindows)
            SettingsSegmentedRow<String>(
              key: const Key('settings_window_effect'),
              icon: Icons.blur_on_rounded,
              title: '窗口材质',
              groupValue: _windowEffect,
              stackOnNarrow: true,
              children: const {
                WINDOW_EFFECT_ACRYLIC: '毛玻璃',
                WINDOW_EFFECT_TRANSPARENT: '透明',
                WINDOW_EFFECT_OPAQUE: '不透明',
              },
              onValueChanged: _onWindowEffectChanged,
            ),
          SettingsSegmentedRow<String>(
            key: const Key('settings_works_view_mode'),
            icon: Icons.grid_view_rounded,
            title: '默认作品视图',
            groupValue: worksViewMode,
            children: const {
              kWorksViewGrid: '封面网格',
              kWorksViewList: '精简列表',
            },
            onValueChanged: (mode) {
              ref.read(worksViewModeProvider.notifier).setMode(mode);
            },
          ),
          SettingsSegmentedRow<String>(
            key: const Key('settings_list_density'),
            icon: Icons.view_agenda_rounded,
            title: '列表密度',
            groupValue: _listDensity,
            children: const {
              'comfortable': '舒适',
              'compact': '紧凑',
            },
            onValueChanged: (value) async {
              setState(() => _listDensity = value);
              await _save({'listDensity': value});
              ref.invalidate(uiSettingsProvider);
            },
          ),
        ],
      ),
      SettingsCard(
        dividerIndent: 48,
        children: [
          SettingsNavigationRow(
            key: const Key('advanced_text_settings_entry'),
            icon: Icons.text_fields_rounded,
            title: '高级字体与颜色自定义',
            subtitle: '自定义界面、播放器与歌词各处字号、字重与颜色',
            onTap: _openAdvancedTextSettings,
          ),
        ],
      ),
    ];
  }

  /// 强调色行: 7 个苹果精选圆形色点 + 自定义圆钮。
  Widget _buildAccentColorRow(BuildContext context) {
    final apple = context.appleColors;
    final isCustomColor = !kAppleAccentPresets.any(
      (p) => p.color.toARGB32() == _themeSeedColor.toARGB32(),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.color_lens_rounded, size: 19, color: apple.textSecondary),
              const SizedBox(width: 12),
              Text(
                '强调色',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: apple.textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                _toHex(_themeSeedColor),
                style: TextStyle(
                  fontSize: 11.5,
                  color: apple.textTertiary,
                  fontFamily: 'monospace',
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final preset in kAppleAccentPresets)
                _AccentDot(
                  key: Key('accent_preset_${preset.hex}'),
                  color: preset.color,
                  tooltip: preset.name,
                  selected:
                      preset.color.toARGB32() == _themeSeedColor.toARGB32(),
                  onTap: () => _onAccentChanged(preset.color, hex: preset.hex),
                ),
              _CustomAccentButton(
                key: const Key('accent_custom_button'),
                activeColor: isCustomColor ? _themeSeedColor : null,
                onTap: _openCustomAccentPicker,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 2. 媒体库与列表
  // ---------------------------------------------------------------------------

  List<Widget> _buildLibrarySection() {
    return [
      SettingsCard(
        children: [
          SettingsNavigationRow(
            icon: Icons.folder_open_rounded,
            title: '音声作品根目录',
            subtitle: _voiceWorkRoot.isEmpty ? '未设置，点击选择目录' : _voiceWorkRoot,
            trailingText: '更改',
            onTap: _changeRootDir,
          ),
        ],
      ),
      SettingsCard(
        onReset: _resetLibrarySection,
        children: [
          SettingsSwitchRow(
            icon: Icons.search_rounded,
            title: '面板内独立搜索栏',
            subtitle: '顶栏已内置全局搜索，此处控制旧版各面板内独立搜索栏',
            value: _searchEnabled,
            onChanged: (value) async {
              setState(() => _searchEnabled = value);
              await _save({'searchEnabled': value});
              ref.invalidate(searchEnabledProvider);
            },
          ),
          if (_searchEnabled) ...[
            SettingsSwitchRow(
              indent: true,
              title: '筛选面板搜索',
              subtitle: '分类与声优列表内独立搜索框',
              value: _searchFilter,
              onChanged: (value) async {
                setState(() => _searchFilter = value);
                await _save({'searchFilter': value});
                ref.invalidate(searchFilterEnabledProvider);
              },
            ),
            SettingsSwitchRow(
              indent: true,
              title: '作品面板搜索',
              subtitle: '作品库内独立搜索框',
              value: _searchWorks,
              onChanged: (value) async {
                setState(() => _searchWorks = value);
                await _save({'searchWorks': value});
                ref.invalidate(searchWorksEnabledProvider);
              },
            ),
            SettingsSwitchRow(
              indent: true,
              title: '音轨面板搜索',
              subtitle: '音轨列表内独立搜索框',
              value: _searchTracks,
              onChanged: (value) async {
                setState(() => _searchTracks = value);
                await _save({'searchTracks': value});
                ref.invalidate(searchTracksEnabledProvider);
              },
            ),
          ],
        ],
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // 3. 播放与音频
  // ---------------------------------------------------------------------------

  List<Widget> _buildAudioSection() {
    final channelSwap =
        ref.watch(audioProvider.select((state) => state.channelSwap));

    return [
      SettingsCard(
        onReset: _resetAudioSection,
        children: [
          SettingsSwitchRow(
            icon: Icons.swap_horiz_rounded,
            title: '左右声道互换',
            subtitle: '播放中即时生效，适合反录制的双声道 ASMR 音声',
            value: channelSwap,
            onChanged: (value) {
              ref.read(audioProvider.notifier).setChannelSwap(value);
            },
          ),
          SettingsSwitchRow(
            icon: Icons.trip_origin_rounded,
            title: Platform.isWindows ? '进度/音量条滑块圆点' : '进度条滑块圆点',
            value: _showSliderThumb,
            onChanged: (value) async {
              setState(() => _showSliderThumb = value);
              await _save({'showSliderThumb': value});
              ref.invalidate(uiSettingsProvider);
            },
          ),
          if (_showSliderThumb)
            SettingsSliderRow(
              icon: Icons.circle_outlined,
              title: '滑块圆点大小',
              value: _sliderThumbSize,
              min: 4,
              max: 16,
              onChanged: (v) => setState(() => _sliderThumbSize = v),
              onChangeEnd: (v) async {
                await _save({'sliderThumbSize': v.round()});
                ref.invalidate(uiSettingsProvider);
              },
            ),
          SettingsSliderRow(
            icon: Icons.line_weight_rounded,
            title: Platform.isWindows ? '进度/音量条粗细' : '进度条粗细',
            value: _sliderThickness,
            min: 1,
            max: 12,
            onChanged: (v) => setState(() => _sliderThickness = v),
            onChangeEnd: (v) async {
              await _save({'sliderThickness': v.round()});
              ref.invalidate(uiSettingsProvider);
            },
          ),
        ],
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // 4. 歌词显示
  // ---------------------------------------------------------------------------

  List<Widget> _buildLyricsSection() {
    return [
      SettingsCard(
        onReset: _resetLyricsSection,
        children: [
          SettingsSegmentedRow<String>(
            icon: Icons.format_align_left_rounded,
            title: '默认对齐方式',
            groupValue: _lyricAlign,
            children: const {
              'left': '靠左',
              'center': '居中',
            },
            onValueChanged: (value) async {
              setState(() => _lyricAlign = value);
              await _save({'lyricAlign': value});
              ref.invalidate(textSettingsProvider);
            },
          ),
          SettingsSliderRow(
            icon: Icons.format_line_spacing_rounded,
            title: '歌词行间距',
            value: _lyricLineGap,
            min: 10,
            max: 40,
            onChanged: (v) => setState(() => _lyricLineGap = v),
            onChangeEnd: (v) async {
              await _save({'lyricLineGap': v.round()});
              ref.invalidate(textSettingsProvider);
            },
          ),
          SettingsSliderRow(
            icon: Icons.hourglass_bottom_rounded,
            title: '手动滚动回正延迟',
            subtitle: '浏览其他歌词后自动回到当前播放行的等待时间',
            value: _lyricScrollBackSeconds.toDouble(),
            min: UiSettings.minLyricScrollBackSeconds.toDouble(),
            max: UiSettings.maxLyricScrollBackSeconds.toDouble(),
            divisions: UiSettings.maxLyricScrollBackSeconds -
                UiSettings.minLyricScrollBackSeconds,
            unit: ' 秒',
            onChanged: (v) =>
                setState(() => _lyricScrollBackSeconds = v.round()),
            onChangeEnd: (v) async {
              await _save({'lyricScrollBackSeconds': v.round()});
              ref.invalidate(uiSettingsProvider);
            },
          ),
          SettingsSwitchRow(
            icon: Icons.timer_outlined,
            title: '悬停行显示起始时间',
            value: _showHoverTime,
            onChanged: (value) async {
              setState(() => _showHoverTime = value);
              await _save({'showHoverTime': value});
              ref.invalidate(uiSettingsProvider);
            },
          ),
          if (!Platform.isAndroid) ...[
            SettingsSwitchRow(
              icon: Icons.threed_rotation_rounded,
              title: '封面 3D 倾斜动画',
              subtitle: '鼠标悬停在桌面歌词页封面时呈现微倾光影',
              value: _coverTilt,
              onChanged: (value) async {
                setState(() => _coverTilt = value);
                await _save({'coverTilt': value});
                ref.invalidate(uiSettingsProvider);
              },
            ),
            SettingsSwitchRow(
              icon: Icons.flip_rounded,
              title: '封面倒影',
              subtitle: '在桌面歌词页封面下方显示柔和镜像倒影',
              value: _coverReflection,
              onChanged: (value) async {
                setState(() => _coverReflection = value);
                await _save({'coverReflection': value});
                ref.invalidate(uiSettingsProvider);
              },
            ),
          ],
          SettingsSwitchRow(
            icon: Icons.subtitles_outlined,
            title: '封面歌词预览',
            subtitle: '窄屏封面页下方显示实时滚动歌词预览',
            value: _showCoverLyric,
            onChanged: (value) async {
              setState(() => _showCoverLyric = value);
              await _save({'showCoverLyric': value});
              ref.invalidate(uiSettingsProvider);
            },
          ),
        ],
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // 5. 窗口与系统 (Windows 专属)
  // ---------------------------------------------------------------------------

  List<Widget> _buildWindowSection() {
    return [
      SettingsCard(
        onReset: _resetWindowSection,
        children: [
          SettingsSwitchRow(
            icon: Icons.close_fullscreen_rounded,
            title: '关闭时最小化到托盘',
            subtitle: '点击关闭按钮时保留后台播放，通过托盘菜单退出',
            value: _closeToTray,
            onChanged: (value) {
              setState(() => _closeToTray = value);
              _save({'closeToTray': value});
            },
          ),
          SettingsSwitchRow(
            icon: Icons.location_on_outlined,
            title: '记住窗口位置',
            value: _rememberWindowPos,
            onChanged: (value) {
              setState(() => _rememberWindowPos = value);
              _save({'rememberWindowPos': value});
            },
          ),
          SettingsSwitchRow(
            icon: Icons.aspect_ratio_rounded,
            title: '记住窗口大小',
            value: _rememberWindowSize,
            onChanged: (value) {
              setState(() => _rememberWindowSize = value);
              _save({'rememberWindowSize': value});
            },
          ),
        ],
      ),
    ];
  }

  // ---------------------------------------------------------------------------
  // 6. 关于与更新
  // ---------------------------------------------------------------------------

  List<Widget> _buildAboutSection(BuildContext context) {
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;

    return [
      SettingsCard(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(
                      alpha: apple.isDark ? 0.20 : 0.12,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: scheme.primary.withValues(alpha: 0.30),
                      width: 0.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.headphones_rounded,
                    size: 22,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Again',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: apple.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '版本 $kAppVersion · 本地音声播放器',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: apple.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (Platform.isWindows || Platform.isAndroid)
            SettingsNavigationRow(
              icon: Icons.system_update_alt_rounded,
              title: '检查更新',
              subtitle: '当前版本 $kAppVersion',
              onTap: _checkUpdate,
            ),
        ],
      ),
      SettingsCard(
        children: [
          SettingsNavigationRow(
            icon: Icons.restart_alt_rounded,
            iconColor: scheme.error,
            title: '重置所有设置',
            titleColor: scheme.error,
            subtitle: '恢复所有外观与偏好设置（保留音声根目录）',
            showChevron: false,
            onTap: _resetAllSettings,
          ),
        ],
      ),
    ];
  }
}

/// 宽屏左侧导航分组项 (macOS System Settings 风格圆角彩色徽标 + 选中胶囊)。
class _SidebarNavTile extends StatefulWidget {
  const _SidebarNavTile({
    super.key,
    required this.meta,
    required this.selected,
    required this.onTap,
  });

  final _SectionMeta meta;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_SidebarNavTile> createState() => _SidebarNavTileState();
}

class _SidebarNavTileState extends State<_SidebarNavTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    final scheme = Theme.of(context).colorScheme;
    final bgColor = widget.selected
        ? scheme.primary.withValues(alpha: apple.isDark ? 0.22 : 0.12)
        : (_hovered ? apple.hoverFill : Colors.transparent);

    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    color: widget.meta.badgeColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    widget.meta.icon,
                    size: 14.5,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.meta.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight:
                          widget.selected ? FontWeight.w600 : FontWeight.w400,
                      color: widget.selected
                          ? (apple.isDark ? Colors.white : scheme.primary)
                          : apple.textPrimary,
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

/// 苹果精选强调色圆点 (选中态带外环光圈 + 白色对勾)。
class _AccentDot extends StatefulWidget {
  const _AccentDot({
    super.key,
    required this.color,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  @override
  State<_AccentDot> createState() => _AccentDotState();
}

class _AccentDotState extends State<_AccentDot> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _hovered ? 1.08 : 1.0,
            duration: const Duration(milliseconds: 120),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 30,
              height: 30,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.selected ? widget.color : Colors.transparent,
                  width: 2,
                ),
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: widget.color,
                  shape: BoxShape.circle,
                  boxShadow: widget.selected
                      ? [
                          BoxShadow(
                            color: widget.color.withValues(alpha: 0.36),
                            blurRadius: 6,
                          ),
                        ]
                      : null,
                ),
                child: widget.selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 13.5,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 强调色末尾「自定义」圆钮 (未命中预设时高亮显示当前自定义色)。
class _CustomAccentButton extends StatefulWidget {
  const _CustomAccentButton({
    super.key,
    required this.activeColor,
    required this.onTap,
  });

  final Color? activeColor;
  final VoidCallback onTap;

  @override
  State<_CustomAccentButton> createState() => _CustomAccentButtonState();
}

class _CustomAccentButtonState extends State<_CustomAccentButton> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final apple = context.appleColors;
    final active = widget.activeColor;
    return Tooltip(
      message: '自定义强调色',
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _hovered ? 1.06 : 1.0,
            duration: const Duration(milliseconds: 120),
            child: Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: active != null
                    ? active.withValues(alpha: apple.isDark ? 0.24 : 0.14)
                    : (_hovered ? apple.selectedFill : apple.hoverFill),
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: active ?? apple.hairline,
                  width: active != null ? 1.2 : 0.5,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: active,
                      gradient: active == null
                          ? const SweepGradient(
                              colors: [
                                Color(0xFFFA2D48),
                                Color(0xFFFF9F0A),
                                Color(0xFF30D158),
                                Color(0xFF0A84FF),
                                Color(0xFFBF5AF2),
                                Color(0xFFFA2D48),
                              ],
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '自定义',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: apple.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
