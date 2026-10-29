import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/features/app_selection/app_selection_entry.dart';
import 'package:clipshare/features/auth/models/authentication_route_args.dart';
import 'package:clipshare/features/auth/pages/authentication_page.dart';
import 'package:clipshare/features/db_editor/pages/db_editor_page.dart';
import 'package:clipshare/features/guide/pages/user_guide_page.dart';
import 'package:clipshare/features/history/pages/history_search_page.dart';
import 'package:clipshare/features/history/pages/preview_page.dart';
import 'package:clipshare/features/home/pages/home_page.dart';
import 'package:clipshare/features/licenses/pages/licenses_page.dart';
import 'package:clipshare/features/logs/pages/log_detail_page.dart';
import 'package:clipshare/features/logs/pages/log_page.dart';
import 'package:clipshare/features/qr_scanner/pages/qr_code_scanner_page.dart';
import 'package:clipshare/features/rules/pages/rule_detail.dart';
import 'package:clipshare/features/rules/pages/rules_page.dart';
import 'package:clipshare/features/rules/pages/script_module_detail.dart';
import 'package:clipshare/features/segment_words/pages/segment_words_page.dart';
import 'package:clipshare/features/settings/pages/settings_section_content.dart';
import 'package:clipshare/features/splash/pages/splash_page.dart';
import 'package:clipshare/features/tags/pages/tag_edit_page.dart';
import 'package:clipshare/features/update_log/pages/update_log_page.dart';
import 'package:clipshare/features/working_mode_selection/pages/working_mode_selection_page.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';

/// 处理无法匹配的 location：只记录日志并停留在当前页，不替换整页导航栈。
/// 外部 intent 的 data（如 content:// 文件 uri）可能被平台层作为路由信息推入，
/// 这类地址不属于应用路由表，默认错误页会把用户当前界面整体顶掉。
void onUnmatchedLocation(BuildContext context, GoRouterState state, GoRouter router) {
  logger.warn('appRouter', 'unmatched location: ${state.uri}, error: ${state.error}');
  final delegate = router.routerDelegate;
  // 冷启动时没有可停留的既有路由，回退启动页避免空白界面
  if (delegate.currentConfiguration.isNotEmpty) {
    return;
  }
  router.go(AppRoutes.splash.path);
}

/// 应用统一路由配置，承接启动页与主控制台之间的切换。
final appRouter = GoRouter(
  navigatorKey: navigatorKey,
  initialLocation: AppRoutes.splash.path,
  onException: onUnmatchedLocation,
  routes: [
    GoRoute(
      path: AppRoutes.splash.path,
      name: AppRoutes.splash.name,
      builder: (context, state) => const SplashPage(),
    ),
    GoRoute(
      path: AppRoutes.home.path,
      name: AppRoutes.home.name,
      builder: (context, state) => const HomePage(),
    ),
    GoRoute(
      path: AppRoutes.imagePreview.path,
      name: AppRoutes.imagePreview.name,
      builder: (context, state) {
        final args = state.extra as PreviewRouteArgs;
        return PreviewPage(
          history: args.history,
          onlyView: args.onlyView,
          single: args.single,
        );
      },
    ),
    // 分词页以非不透明整页叠加在来源页面之上，供 BackdropFilter 采样实现高斯模糊背景
    GoRoute(
      path: AppRoutes.segmentWords.path,
      name: AppRoutes.segmentWords.name,
      pageBuilder: (context, state) {
        final args = state.extra as SegmentWordsRouteArgs;
        return CustomTransitionPage(
          opaque: false,
          child: SegmentWordsPage(text: args.text),
          transitionsBuilder: (context, animation, secondaryAnimation, child) => child,
        );
      },
    ),
    GoRoute(
      path: AppRoutes.tagEdit.path,
      name: AppRoutes.tagEdit.name,
      builder: (context, state) {
        final args = state.extra as TagEditRouteArgs;
        return TagEditPage(hisId: args.hisId);
      },
    ),
    GoRoute(
      path: AppRoutes.rules.path,
      name: AppRoutes.rules.name,
      builder: (context, state) => const RulesPage(),
    ),
    GoRoute(
      path: AppRoutes.ruleDetail.path,
      name: AppRoutes.ruleDetail.name,
      builder: (context, state) => const RuleDetail(),
    ),
    GoRoute(
      path: AppRoutes.scriptModuleDetail.path,
      name: AppRoutes.scriptModuleDetail.name,
      builder: (context, state) => const ScriptModuleDetail(),
    ),
    GoRoute(
      path: AppRoutes.appSelection.path,
      name: AppRoutes.appSelection.name,
      builder: (context, state) {
        final args = state.extra as AppSelectionRouteArgs;
        return args.buildPage();
      },
    ),
    GoRoute(
      path: AppRoutes.userGuide.path,
      name: AppRoutes.userGuide.name,
      builder: (context, state) => const UserGuidePage(),
    ),
    GoRoute(
      path: AppRoutes.settingsSection.path,
      name: AppRoutes.settingsSection.name,
      builder: (context, state) {
        final args = state.extra as SettingsSectionRouteArgs;
        return SettingsSectionContentPage(
          section: args.section,
          highlightedSearchId: args.highlightedSearchId,
        );
      },
    ),
    GoRoute(
      path: AppRoutes.authentication.path,
      name: AppRoutes.authentication.name,
      builder: (context, state) {
        final args = state.extra as AuthenticationRouteArgs;
        return AuthenticationPage(args: args);
      },
    ),
    GoRoute(
      path: AppRoutes.workingModeSelection.path,
      name: AppRoutes.workingModeSelection.name,
      builder: (context, state) => const WorkingModeSelectionPage(),
    ),
    GoRoute(
      path: AppRoutes.qrScanner.path,
      name: AppRoutes.qrScanner.name,
      builder: (context, state) => const QRCodeScannerPage(),
    ),
    GoRoute(
      path: AppRoutes.logs.path,
      name: AppRoutes.logs.name,
      builder: (context, state) => const LogPage(),
    ),
    GoRoute(
      path: AppRoutes.logDetail.path,
      name: AppRoutes.logDetail.name,
      builder: (context, state) {
        final args = state.extra as LogDetailRouteArgs;
        return LogDetailPage(file: args.file);
      },
    ),
    GoRoute(
      path: AppRoutes.dbEditor.path,
      name: AppRoutes.dbEditor.name,
      builder: (context, state) => const DbEditorPage(),
    ),
    GoRoute(
      path: AppRoutes.historySearch.path,
      name: AppRoutes.historySearch.name,
      builder: (context, state) => const HistorySearchPage(),
    ),
    GoRoute(
      path: AppRoutes.licenses.path,
      name: AppRoutes.licenses.name,
      builder: (context, state) => const LicensesPage(),
    ),
    GoRoute(
      path: AppRoutes.updateLog.path,
      name: AppRoutes.updateLog.name,
      builder: (context, state) => const UpdateLogPage(),
    ),
  ],
);
