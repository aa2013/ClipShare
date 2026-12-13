import 'dart:async';

import 'package:clipshare/features/history/pages/history_search_page.dart';
import 'package:clipshare/features/history/providers/search_provider.dart';
import 'package:clipshare/features/history/widgets/search/history_search_bar.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n_global.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/shared/models/history/search_filter.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/search_notifier_fakes.dart';

/// 上一页（历史列表）的占位文案，用来确认已经退回。
const _listMarker = 'history-list';

final _page = find.byType(HistorySearchPage);
final _backButton = find.byType(AppBarBackButton);

void main() {
  late RecordingSearchNotifier search;

  setUp(() {
    l10n = AppLocalizationsEn();
    search = RecordingSearchNotifier();
  });

  /// 渲染列表占位页后压入搜索页，返回容器供断言已生效条件。
  ///
  /// [seed] 需在搜索状态源构建完成后写入，用于预置进入页面前的生效条件。
  Future<ProviderContainer> pumpPage(
    WidgetTester tester, {
    SearchFilter? seed,
  }) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const Scaffold(body: Text(_listMarker)),
        ),
        GoRoute(
          path: AppRoutes.historySearch.path,
          name: AppRoutes.historySearch.name,
          builder: (context, state) => const HistorySearchPage(),
        ),
      ],
    );
    addTearDown(router.dispose);
    final container = ProviderContainer(overrides: [
      searchProvider(null).overrideWith(() => search),
    ]);
    addTearDown(container.dispose);
    // 触发假 Notifier 的 build，再预置生效条件。
    container.read(searchProvider(null));
    if (seed != null) {
      search.seed(seed);
    }
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          routerConfig: router,
        ),
      ),
    );
    unawaited(router.pushNamed(AppRoutes.historySearch.name));
    await tester.pumpAndSettle();
    return container;
  }

  testWidgets('进入搜索页回填生效关键词，草稿不改变已生效条件', (tester) async {
    final container = await pumpPage(
      tester,
      seed: SearchFilter(content: 'clip'),
    );

    expect(_page, findsOneWidget);
    expect(find.byType(HistorySearchBar), findsOneWidget);
    final field = tester.widget<EditableText>(find.byType(EditableText));
    expect(field.controller.text, 'clip');
    expect(container.read(searchProvider(null)).filter.content, 'clip');
  });

  testWidgets('提交关键词后应用条件并返回列表', (tester) async {
    final container = await pumpPage(
      tester,
      seed: SearchFilter(content: 'clip'),
    );

    await tester.enterText(find.byType(EditableText), 'clip2');
    await tester.pump();
    await tester.tap(find.byIcon(Icons.search_rounded));
    await tester.pumpAndSettle();

    expect(_page, findsNothing);
    expect(find.text(_listMarker), findsOneWidget);
    expect(search.applied, isNotNull);
    expect(search.applied!.content, 'clip2');
    expect(container.read(searchProvider(null)).filter.content, 'clip2');
  });

  testWidgets('返回弹出搜索页并丢弃草稿', (tester) async {
    final container = await pumpPage(
      tester,
      seed: SearchFilter(content: 'keep'),
    );

    await tester.enterText(find.byType(EditableText), 'draft');
    await tester.pump();
    await tester.tap(_backButton);
    await tester.pumpAndSettle();

    expect(_page, findsNothing);
    expect(find.text(_listMarker), findsOneWidget);
    expect(search.applied, isNull);
    expect(container.read(searchProvider(null)).filter.content, 'keep');
  });
}
