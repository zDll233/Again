import 'package:again/common/paths.dart';
import 'package:again/utils/json_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

const double TITLEBAR_HEIGHT = 48.0;
const double PLAYER_WIDGET_HEIGHT = 92.0;

/// 作品库视图模式 (config.json `worksViewMode`: 'grid' | 'list')。
const String kWorksViewGrid = 'grid';
const String kWorksViewList = 'list';
const String kDefaultWorksViewMode = kWorksViewGrid;

const List<String> AUDIO_EXTENSIONS = [
  '.mp3',
  '.wav',
  '.aac',
  '.flac',
  '.ogg',
  '.m4a',
];

const List<String> IMG_EXTENSIONS = [
  '.jpg',
  '.jpeg',
  '.png',
  '.webp',
];

const String DELETE_SCRIPT_PATH = 'scripts/delete.ps1';

/// 窗口背景效果模式 (config.json `windowEffect`)。
const String WINDOW_EFFECT_TRANSPARENT = 'transparent';
const String WINDOW_EFFECT_ACRYLIC = 'acrylic';
const String WINDOW_EFFECT_OPAQUE = 'opaque';

/// 默认主题色 (config.json `themeSeedColor` 缺省值, #RRGGBB, Apple Music 绯红)。
const String kDefaultThemeSeedHex = '#FA2D48';

/// 主题明暗模式 (config.json `themeMode`: 'dark' | 'light' | 'system')。
const String kThemeModeDark = 'dark';
const String kThemeModeLight = 'light';
const String kThemeModeSystem = 'system';
const String kDefaultThemeMode = kThemeModeDark;

// 布尔开关缺省值 (读取处与重置块统一引用, 避免语义默认与重置默认不一致)
const bool kDefaultCloseToTray = true;
const bool kDefaultRememberWindowPos = false;
const bool kDefaultRememberWindowSize = true;
const bool kDefaultSearchEnabled = false;

// 非 autoDispose: 全局共享同一实例, 复用其按路径串行化的写入队列,
// 避免启动时多个调用点各自 new 一个 JsonStorage 并发读改写配置。
final configJsonProvider = Provider<JsonStorage>((ref) {
  return JsonStorage(pathResolver: configFilePath);
});

final historyJsonProvider = Provider<JsonStorage>((ref) {
  return JsonStorage(pathResolver: historyFilePath);
});
