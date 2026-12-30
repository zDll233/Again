import 'dart:io';

import 'package:again/common/const.dart';
import 'package:again/models/voice_item.dart';
import 'package:again/models/voice_work.dart';
import 'package:again/pages/lists/filter_panel/filter_panel.dart';
import 'package:again/pages/lists/tracks_panel/tracks_list.dart';
import 'package:again/pages/lists/tracks_panel/tracks_panel.dart';
import 'package:again/pages/lists/works_panel/works_list.dart';
import 'package:again/pages/lists/works_panel/works_panel.dart';
import 'package:again/pages/window_title_bar/global_search_bar.dart';
import 'package:again/pages/window_title_bar/tool_buttons/works_view_toggle_btn.dart';
import 'package:again/services/ui/presentation/filter/category/category_notifier.dart';
import 'package:again/services/ui/presentation/filter/category/category_state.dart';
import 'package:again/services/ui/presentation/filter/cv/cv_notifier.dart';
import 'package:again/services/ui/presentation/filter/cv/cv_state.dart';
import 'package:again/services/ui/presentation/voice_item/voice_item_notifier.dart';
import 'package:again/services/ui/presentation/voice_item/voice_item_state.dart';
import 'package:again/services/ui/presentation/voice_work/voice_work_notifier.dart';
import 'package:again/services/ui/presentation/voice_work/voice_work_state.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:again/utils/json_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  VoiceWork makeWork({
    required String title,
    String sourceId = '',
    String category = 'ASMR',
  }) =>
      VoiceWork(
        title: title,
        sourceId: sourceId,
        directoryPath: '${tempDir.path}/$title',
        coverPath: '',
        category: category,
        createdAt: null,
      );

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('again_phase2_test');
  });

  tearDown(() async {
    for (var i = 0; i < 6; i++) {
      try {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
  });

  group('全局搜索匹配逻辑', () {
    test('支持标题、假名罗马音、RJ 编号、CV 名以及多词组合匹配', () {
      final work = makeWork(
        title: '花澤&早見-ささやき癒やし時間',
        sourceId: 'RJ01234567',
      );

      expect(voiceWorkMatchesQuery(work, ''), isTrue);
      expect(voiceWorkMatchesQuery(work, '癒やし'), isTrue);
      expect(voiceWorkMatchesQuery(work, 'rj0123'), isTrue);
      expect(voiceWorkMatchesQuery(work, '早見'), isTrue);
      expect(voiceWorkMatchesQuery(work, 'sasayaki'), isTrue);
      expect(voiceWorkMatchesQuery(work, '花澤 rj0123'), isTrue);
      expect(voiceWorkMatchesQuery(work, '花澤 RJ999999'), isFalse);
    });

    test('音轨搜索支持标题与假名罗马音', () {
      final item = VoiceItem(
        title: '01_みみかきタイム',
        filePath: '/w/01.mp3',
        voiceWorkPath: '/w',
      );

      expect(voiceItemMatchesQuery(item, 'みみかき'), isTrue);
      expect(voiceItemMatchesQuery(item, 'mimikaki'), isTrue);
      expect(voiceItemMatchesQuery(item, '01 mimikaki'), isTrue);
      expect(voiceItemMatchesQuery(item, '不存在'), isFalse);
    });
  });

  group('封面网格与列表双视图切换', () {
    testWidgets('默认渲染 GridView，点击视图切换按钮切换为列表', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final works = [
        makeWork(title: 'CVA-作品一', sourceId: 'RJ100001'),
        makeWork(title: 'CVB-作品二', sourceId: 'RJ100002'),
      ];

      final container = ProviderContainer(
        overrides: [
          configJsonProvider.overrideWithValue(
            JsonStorage(filePath: '${tempDir.path}/config.json'),
          ),
          uiSettingsProvider.overrideWith((ref) async => const UiSettings()),
          voiceWorkProvider.overrideWith(() => _StubVoiceWorkNotifier(works)),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppleTheme(kDefaultThemeSeed, Brightness.dark),
            home: const Scaffold(
              body: Column(
                children: [
                  WorksViewToggleBtn(),
                  Expanded(child: WorksPanel()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // 默认网格视图
      expect(container.read(worksViewModeProvider), kWorksViewGrid);
      expect(find.byType(GridView), findsOneWidget);
      expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
      expect(find.text('CVA-作品一'), findsOneWidget);
      expect(find.text('RJ100001'), findsOneWidget);

      // 切换为列表视图
      await tester.tap(find.byType(WorksViewToggleBtn));
      await tester.pump();

      expect(container.read(worksViewModeProvider), kWorksViewList);
      expect(find.byType(GridView), findsNothing);
      expect(find.byType(ScrollablePositionedList), findsOneWidget);
      expect(find.byIcon(Icons.view_list_rounded), findsOneWidget);
    });

    test('worksViewMode 切换写入 config.json; persist:false 不写', () async {
      final config = JsonStorage(filePath: '${tempDir.path}/config.json');
      final container = ProviderContainer(
        overrides: [configJsonProvider.overrideWithValue(config)],
      );
      addTearDown(container.dispose);

      container.read(worksViewModeProvider.notifier).setMode(kWorksViewList);
      await _waitFor(
        () async => (await config.read())['worksViewMode'] == kWorksViewList,
      );
      expect((await config.read())['worksViewMode'], kWorksViewList);

      container
          .read(worksViewModeProvider.notifier)
          .setMode(kWorksViewGrid, persist: false);
      expect(container.read(worksViewModeProvider), kWorksViewGrid);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect((await config.read())['worksViewMode'], kWorksViewList);
    });

    testWidgets('折叠式全局搜索: 默认仅显示放大镜图标, 点击展开/过滤/失焦保持/清除收起/Esc/Ctrl+K',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final works = [
        makeWork(title: '声优甲-雨夜耳语', sourceId: 'RJ111111'),
        makeWork(title: '声优乙-海边白噪音', sourceId: 'RJ222222'),
      ];
      final expandedEvents = <bool>[];
      final otherFocus = FocusNode();
      addTearDown(otherFocus.dispose);

      final container = ProviderContainer(
        overrides: [
          configJsonProvider.overrideWithValue(
            JsonStorage(filePath: '${tempDir.path}/config.json'),
          ),
          uiSettingsProvider.overrideWith((ref) async => const UiSettings()),
          voiceWorkProvider.overrideWith(() => _StubVoiceWorkNotifier(works)),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppleTheme(kDefaultThemeSeed, Brightness.light),
            home: Scaffold(
              body: Column(
                children: [
                  Row(
                    children: [
                      Focus(
                        focusNode: otherFocus,
                        child: const SizedBox(
                          key: Key('outside_focus_target'),
                          width: 24,
                          height: 24,
                        ),
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.all(8),
                        child: GlobalSearchBar(
                          onExpandedChanged: expandedEvents.add,
                        ),
                      ),
                    ],
                  ),
                  const Expanded(child: WorksPanel()),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // 1. 默认折叠态: 只有放大镜按钮, 没有 TextField
      expect(find.byKey(const Key('global_search_toggle_btn')), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('声优甲-雨夜耳语'), findsOneWidget);
      expect(find.text('声优乙-海边白噪音'), findsOneWidget);

      // 2. 点击放大镜展开并自动聚焦
      await tester.tap(find.byKey(const Key('global_search_toggle_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('global_search_toggle_btn')), findsNothing);
      expect(find.byType(TextField), findsOneWidget);
      expect(expandedEvents, [true]);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.focusNode?.hasFocus, isTrue);

      // 3. 未输入关键词直接失焦 -> 自动收回为放大镜按钮
      otherFocus.requestFocus();
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('global_search_toggle_btn')), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(expandedEvents, [true, false]);

      // 4. 触发聚焦请求 (模拟 Ctrl+K) -> 自动展开并聚焦
      container.read(globalSearchFocusRequestProvider.notifier).state++;
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      expect(expandedEvents, [true, false, true]);
      expect(
        tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
        isTrue,
      );

      // 5. 输入 RJ222222 实时过滤, 失焦后仍保持展开防止忘记过滤
      await tester.enterText(find.byType(TextField), 'RJ222222');
      await tester.pump();

      expect(find.text('声优甲-雨夜耳语'), findsNothing);
      expect(find.text('声优乙-海边白噪音'), findsOneWidget);
      expect(find.text('1 / 2'), findsOneWidget);

      otherFocus.requestFocus();
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      expect(find.byKey(const Key('global_search_toggle_btn')), findsNothing);

      // 6. 点击清除/关闭按钮 -> 清空过滤、取消聚焦并收回为放大镜图标
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      expect(container.read(globalSearchQueryProvider), '');
      expect(find.byType(TextField), findsNothing);
      expect(find.byKey(const Key('global_search_toggle_btn')), findsOneWidget);
      expect(find.text('声优甲-雨夜耳语'), findsOneWidget);
      expect(find.text('声优乙-海边白噪音'), findsOneWidget);
      expect(expandedEvents, [true, false, true, false]);

      // 7. Esc 键: 有文字时先清空并保持展开, 文字为空时再按 Esc 立刻收起
      await tester.tap(find.byKey(const Key('global_search_toggle_btn')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '雨夜');
      await tester.pump();
      expect(container.read(globalSearchQueryProvider), '雨夜');

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(container.read(globalSearchQueryProvider), '');
      expect(find.byType(TextField), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsNothing);
      expect(find.byKey(const Key('global_search_toggle_btn')), findsOneWidget);
    });

    testWidgets('窄屏折叠搜索展开后自适应占满顶栏中段弹性空间', (tester) async {
      tester.view.physicalSize = const Size(420, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppleTheme(kDefaultThemeSeed, Brightness.dark),
            home: const Scaffold(
              body: SizedBox(
                width: 420,
                height: 48,
                child: Row(
                  children: [
                    SizedBox(width: 40),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: GlobalSearchBar(isNarrow: true),
                      ),
                    ),
                    SizedBox(width: 140),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // 折叠态宽 32
      expect(
        tester.getSize(find.byType(GlobalSearchBar)).width,
        closeTo(32, 0.5),
      );

      // 展开后占满中段弹性宽度 (420 - 40 - 140 = 240), 高 32
      await tester.tap(find.byKey(const Key('global_search_toggle_btn')));
      await tester.pumpAndSettle();

      final expandedSize = tester.getSize(find.byType(GlobalSearchBar));
      expect(expandedSize.width, closeTo(240, 0.5));
      expect(expandedSize.height, closeTo(32, 0.5));
    });
  });

  group('单列侧边栏与作品详情头', () {
    testWidgets('单列侧边栏垂直展示分类与声优, 有筛选条件时显示重置胶囊',
        (tester) async {
      tester.view.physicalSize = const Size(236, 720);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          configJsonProvider.overrideWithValue(
            JsonStorage(filePath: '${tempDir.path}/config.json'),
          ),
          uiSettingsProvider.overrideWith((ref) async => const UiSettings()),
          categoryProvider.overrideWith(
            () => _StubCategoryNotifier(
              ['All', 'ASMR', '电台'],
              selected: 'ASMR',
              selectedIndex: 1,
            ),
          ),
          cvProvider.overrideWith(
            () => _StubCvNotifier(['All', '花泽香菜', '早见沙织']),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppleTheme(kDefaultThemeSeed, Brightness.dark),
            home: const Scaffold(
              body: SizedBox(width: 236, child: FilterPanel()),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('筛选'), findsOneWidget);
      expect(find.text('重置'), findsOneWidget);
      expect(find.text('分类'), findsOneWidget);
      expect(find.text('全部'), findsOneWidget);
      expect(find.text('ASMR'), findsOneWidget);
      expect(find.text('声优'), findsOneWidget);
      expect(find.text('花泽香菜'), findsOneWidget);
      expect(find.text('早见沙织'), findsOneWidget);
    });

    testWidgets('作品详情头展示封面/标题/RJ徽标/可点击CV标签与2位等宽序号音轨',
        (tester) async {
      tester.view.physicalSize = const Size(800, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final work = makeWork(
        title: '花泽&早见-深夜电台',
        sourceId: 'RJ555666',
      );
      final tracks = [
        VoiceItem(title: '开场白', filePath: '/w/1.mp3', voiceWorkPath: '/w'),
        VoiceItem(title: '晚安故事', filePath: '/w/2.mp3', voiceWorkPath: '/w'),
      ];

      final container = ProviderContainer(
        overrides: [
          configJsonProvider.overrideWithValue(
            JsonStorage(filePath: '${tempDir.path}/config.json'),
          ),
          uiSettingsProvider.overrideWith((ref) async => const UiSettings()),
          voiceWorkProvider.overrideWith(
            () => _StubVoiceWorkNotifier([work], selected: work),
          ),
          voiceItemProvider.overrideWith(
            () => _StubVoiceItemNotifier(tracks),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppleTheme(kDefaultThemeSeed, Brightness.dark),
            home: const Scaffold(body: TracksPanel()),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('花泽&早见-深夜电台'), findsOneWidget);
      expect(find.text('RJ555666'), findsOneWidget);
      expect(find.text('花泽'), findsOneWidget);
      expect(find.text('早见'), findsOneWidget);
      expect(find.text('2 首音轨'), findsOneWidget);
      expect(find.text('01'), findsOneWidget);
      expect(find.text('02'), findsOneWidget);
      expect(find.text('开场白'), findsOneWidget);
      expect(find.text('晚安故事'), findsOneWidget);
    });
  });
}

Future<void> _waitFor(
  Future<bool> Function() check, {
  Duration timeout = const Duration(seconds: 3),
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (await check()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  throw StateError('等待超时: 条件未成立');
}

class _StubVoiceWorkNotifier extends VoiceWorkNotifier {
  _StubVoiceWorkNotifier(this._values, {this.selected});

  final List<VoiceWork> _values;
  final VoiceWork? selected;

  @override
  VoiceWorkState build() => VoiceWorkState(
        values: _values,
        cachedSelectedItem: selected,
        selectedIndex: selected == null ? -1 : _values.indexOf(selected!),
      );
}

class _StubVoiceItemNotifier extends VoiceItemNotifier {
  _StubVoiceItemNotifier(this._values);

  final List<VoiceItem> _values;

  @override
  VoiceItemState build() => VoiceItemState(values: _values);
}

class _StubCategoryNotifier extends CategoryNotifier {
  _StubCategoryNotifier(
    this._values, {
    this.selected = 'All',
    this.selectedIndex = 0,
  });

  final List<String> _values;
  final String selected;
  final int selectedIndex;

  @override
  CategoryState build() => CategoryState(
        values: _values,
        cachedSelectedItem: selected,
        selectedIndex: selectedIndex,
      );
}

class _StubCvNotifier extends CvNotifier {
  _StubCvNotifier(this._values);

  final List<String> _values;

  @override
  CvState build() => CvState(
        values: _values,
        cachedSelectedItem: _values.isNotEmpty ? _values.first : null,
        selectedIndex: 0,
      );
}
