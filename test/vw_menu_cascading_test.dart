import 'dart:io';

import 'package:again/common/const.dart';
import 'package:again/models/voice_work.dart';
import 'package:again/pages/lists/works_panel/vw_menu_btn.dart';
import 'package:again/pages/lists/works_panel/works_panel.dart';
import 'package:again/services/ui/presentation/filter/category/category_notifier.dart';
import 'package:again/services/ui/presentation/filter/category/category_state.dart';
import 'package:again/services/ui/presentation/filter/cv/cv_notifier.dart';
import 'package:again/services/ui/presentation/filter/cv/cv_state.dart';
import 'package:again/services/ui/presentation/voice_work/voice_work_notifier.dart';
import 'package:again/services/ui/presentation/voice_work/voice_work_state.dart';
import 'package:again/services/ui/theme/theme_provider.dart';
import 'package:again/services/ui/theme/ui_settings.dart';
import 'package:again/services/ui/ui_providers.dart';
import 'package:again/utils/json_storage.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingCvNotifier extends CvNotifier {
  final List<(String, String)> selectedCalls = [];

  @override
  CvState build() => CvState(values: const ['All', '花泽香菜', '早见沙织']);

  @override
  Future<void> selectFromVoiceWork(String cvName, String category) async {
    selectedCalls.add((cvName, category));
  }
}

class _RecordingVoiceWorkNotifier extends VoiceWorkNotifier {
  _RecordingVoiceWorkNotifier(this._works);

  final List<VoiceWork> _works;
  final List<(VoiceWork, String)> movedCalls = [];
  final List<VoiceWork> deletedCalls = [];

  @override
  VoiceWorkState build() => VoiceWorkState(values: _works);

  @override
  Future<void> changeCategory(
    VoiceWork movedVoiceWork,
    String newCategory,
  ) async {
    movedCalls.add((movedVoiceWork, newCategory));
  }

  @override
  Future<void> deleteVoiceWork(VoiceWork movedVoiceWork) async {
    deletedCalls.add(movedVoiceWork);
  }
}

class _StubCategoryNotifier extends CategoryNotifier {
  _StubCategoryNotifier(this._categories);

  final List<String> _categories;

  @override
  CategoryState build() => CategoryState(values: _categories);
}

void main() {
  final deleteLabel = Platform.isWindows ? '移至回收站' : '删除作品';

  VoiceWork makeWork({
    String title = '花泽香菜&早见沙织-夏夜耳语',
    String sourceId = 'RJ123456',
    String category = 'ASMR',
  }) {
    return VoiceWork(
      title: title,
      sourceId: sourceId,
      directoryPath: '/tmp/$category/$title',
      coverPath: '',
      category: category,
      createdAt: null,
    );
  }

  group('VwMenuBtn 苹果风格级联多级菜单', () {
    testWidgets('点击展开二级菜单, 悬停/点击「查看声优」时二级与三级菜单同时可见, 点击声优触发回调并关闭',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final work = makeWork();
      final cvNotifier = _RecordingCvNotifier();
      final vwNotifier = _RecordingVoiceWorkNotifier([work]);
      final openEvents = <bool>[];

      final container = ProviderContainer(
        overrides: [
          categoryProvider.overrideWith(
            () => _StubCategoryNotifier(['All', 'ASMR', '电台', '助眠']),
          ),
          cvProvider.overrideWith(() => cvNotifier),
          voiceWorkProvider.overrideWith(() => vwNotifier),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppleTheme(kDefaultThemeSeed, Brightness.dark),
            home: Scaffold(
              body: Center(
                child: VwMenuBtn(
                  voiceWork: work,
                  onMenuOpenChanged: openEvents.add,
                ),
              ),
            ),
          ),
        ),
      );

      // 点击触发按钮展开二级菜单
      await tester.tap(find.byType(VwMenuBtn));
      await tester.pumpAndSettle();

      expect(openEvents, [true]);
      expect(find.text('复制 RJ123456'), findsOneWidget);
      expect(find.text('查看声优'), findsOneWidget);
      expect(find.text('移动到分类'), findsOneWidget);
      expect(find.text(deleteLabel), findsOneWidget);
      // 尚未展开三级菜单
      expect(find.text('花泽香菜'), findsNothing);

      // 鼠标悬停在「查看声优」上展开三级菜单
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);
      await mouse.moveTo(tester.getCenter(find.text('查看声优')));
      await tester.pumpAndSettle();

      // 关键断言: 三级菜单展开的同时, 二级菜单项仍然存在于树中可见 (真正级联, 非取代)
      expect(find.text('复制 RJ123456'), findsOneWidget);
      expect(find.text(deleteLabel), findsOneWidget);
      expect(find.text('花泽香菜'), findsOneWidget);
      expect(find.text('早见沙织'), findsOneWidget);

      // 点击三级菜单中的声优, 触发回调并自动关闭全部菜单
      await tester.tap(find.text('早见沙织'));
      await tester.pumpAndSettle();

      expect(cvNotifier.selectedCalls, [('早见沙织', 'ASMR')]);
      expect(find.text('早见沙织'), findsNothing);
      expect(find.text('复制 RJ123456'), findsNothing);
      expect(openEvents, [true, false]);
      expect(tester.takeException(), isNull);
    });

    testWidgets('点击「移动到分类」级联展开目标分类 (排除 All 与当前分类), 点击后触发移动并关闭',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final work = makeWork(category: 'ASMR');
      final vwNotifier = _RecordingVoiceWorkNotifier([work]);

      final container = ProviderContainer(
        overrides: [
          categoryProvider.overrideWith(
            () => _StubCategoryNotifier(['All', 'ASMR', '电台', '助眠']),
          ),
          cvProvider.overrideWith(_RecordingCvNotifier.new),
          voiceWorkProvider.overrideWith(() => vwNotifier),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppleTheme(kDefaultThemeSeed, Brightness.light),
            home: Scaffold(
              body: Center(
                child: VwMenuBtn(
                  voiceWork: work,
                  frostedCircle: true,
                ),
              ),
            ),
          ),
        ),
      );

      // 展开二级菜单
      await tester.tap(find.byType(VwMenuBtn));
      await tester.pumpAndSettle();

      // 点击「移动到分类」展开三级菜单
      await tester.tap(find.text('移动到分类'));
      await tester.pumpAndSettle();

      // 关键断言: 二级与三级菜单同时可见, 且排除了 All 与当前分类 ASMR
      expect(find.text('复制 RJ123456'), findsOneWidget);
      expect(find.text(deleteLabel), findsOneWidget);
      expect(find.text('电台'), findsOneWidget);
      expect(find.text('助眠'), findsOneWidget);
      expect(find.text('All'), findsNothing);
      expect(find.text('ASMR'), findsNothing);

      // 点击目标分类「助眠」, 触发 changeCategory 并关闭全部菜单
      await tester.tap(find.text('助眠'));
      await tester.pumpAndSettle();

      expect(vwNotifier.movedCalls, [(work, '助眠')]);
      expect(find.text('助眠'), findsNothing);
      expect(find.text(deleteLabel), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('无编号与无其他分类时对应菜单项为禁用态', (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final work = makeWork(sourceId: '', category: 'ASMR');
      final vwNotifier = _RecordingVoiceWorkNotifier([work]);

      final container = ProviderContainer(
        overrides: [
          categoryProvider.overrideWith(
            () => _StubCategoryNotifier(['All', 'ASMR']),
          ),
          cvProvider.overrideWith(_RecordingCvNotifier.new),
          voiceWorkProvider.overrideWith(() => vwNotifier),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppleTheme(kDefaultThemeSeed, Brightness.dark),
            home: Scaffold(
              body: Center(child: VwMenuBtn(voiceWork: work)),
            ),
          ),
        ),
      );

      await tester.tap(find.byType(VwMenuBtn));
      await tester.pumpAndSettle();

      final copyBtn = tester.widget<MenuItemButton>(
        find.ancestor(
          of: find.text('无编号'),
          matching: find.byType(MenuItemButton),
        ),
      );
      expect(copyBtn.onPressed, isNull);

      final moveSubmenu = tester.widget<SubmenuButton>(
        find.ancestor(
          of: find.text('移动到分类'),
          matching: find.byType(SubmenuButton),
        ),
      );
      expect(moveSubmenu.menuChildren, isEmpty);
      expect(tester.takeException(), isNull);
    });

    testWidgets('网格卡片打开菜单后鼠标离开卡片时, 右上角菜单按钮与菜单保持稳定可用直到关闭',
        (tester) async {
      tester.view.physicalSize = const Size(1200, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final tempDir = Directory.systemTemp.createTempSync('again_menu_grid_');
      addTearDown(() {
        try {
          if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
        } catch (_) {}
      });

      final work = makeWork();
      final cvNotifier = _RecordingCvNotifier();
      final vwNotifier = _RecordingVoiceWorkNotifier([work]);

      final container = ProviderContainer(
        overrides: [
          configJsonProvider.overrideWithValue(
            JsonStorage(filePath: '${tempDir.path}/config.json'),
          ),
          uiSettingsProvider.overrideWith((ref) async => const UiSettings()),
          categoryProvider.overrideWith(
            () => _StubCategoryNotifier(['All', 'ASMR', '电台']),
          ),
          cvProvider.overrideWith(() => cvNotifier),
          voiceWorkProvider.overrideWith(() => vwNotifier),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: buildAppleTheme(kDefaultThemeSeed, Brightness.dark),
            home: const Scaffold(body: WorksPanel()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: Offset.zero);
      addTearDown(mouse.removePointer);

      // 悬停到卡片显示右上角菜单按钮
      final menuBtnFinder = find.byType(VwMenuBtn);
      await mouse.moveTo(tester.getCenter(menuBtnFinder));
      await tester.pumpAndSettle();

      // 点击打开二级菜单
      await tester.tap(menuBtnFinder);
      await tester.pumpAndSettle();
      expect(find.text('查看声优'), findsOneWidget);

      // 鼠标移出卡片前往弹出的二级菜单「查看声优」
      await mouse.moveTo(tester.getCenter(find.text('查看声优')));
      await tester.pumpAndSettle();

      // 关键断言: 鼠标已离开卡片, 但菜单按钮的 AnimatedOpacity 仍为 1.0 且二级/三级菜单完整可见
      final opacityWidget = tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: menuBtnFinder,
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(opacityWidget.opacity, 1.0);
      expect(find.text('花泽香菜'), findsOneWidget);
      expect(find.text(deleteLabel), findsOneWidget);

      // 点击三级菜单项, 菜单关闭后右上角按钮淡出
      await tester.tap(find.text('花泽香菜'));
      await tester.pumpAndSettle();

      expect(cvNotifier.selectedCalls, [('花泽香菜', 'ASMR')]);
      final closedOpacity = tester.widget<AnimatedOpacity>(
        find
            .ancestor(
              of: menuBtnFinder,
              matching: find.byType(AnimatedOpacity),
            )
            .first,
      );
      expect(closedOpacity.opacity, 0.0);
      expect(tester.takeException(), isNull);
    });
  });
}
