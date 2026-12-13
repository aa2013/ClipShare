import 'dart:async';

import 'package:clipshare/features/history/pages/modify_content_page.dart';
import 'package:clipshare/l10n/gen/app_localizations_en.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/routing/app_routes.dart';
import 'package:clipshare/routing/router.dart';
import 'package:clipshare/shared/widgets/app_bar_back_button.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/history_notifier_fakes.dart';

void main() {
  setUp(() {
    l10n = AppLocalizationsEn();
  });

  testWidgets('弹窗路由：根路由展示弹窗内容，可压入共用路由并返回', (tester) async {
    final router = createPopupRouter(
      rootBuilder: (context) => const Center(child: Text('popup-root')),
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          theme: CTheme.light(material: const CMaterialConfig(useBlur: false)),
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('popup-root'), findsOneWidget);

    unawaited(
      router.pushNamed(
        AppRoutes.modifyContent.name,
        extra: ModifyContentRouteArgs(history: testHistory(content: 'origin')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ModifyContentPage), findsOneWidget);

    await tester.tap(find.byType(AppBarBackButton));
    await tester.pumpAndSettle();
    expect(find.byType(ModifyContentPage), findsNothing);
    expect(find.text('popup-root'), findsOneWidget);
  });
}
