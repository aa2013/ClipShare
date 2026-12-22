import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/features/auth/models/authentication_route_args.dart';
import 'package:clipshare/features/auth/pages/authentication_page.dart';
import 'package:clipshare/features/db_editor/pages/db_editor_page.dart';
import 'package:clipshare/features/guide/pages/user_guide_page.dart';
import 'package:clipshare/features/history/pages/history_search_page.dart';
import 'package:clipshare/features/history/pages/modify_content_page.dart';
import 'package:clipshare/features/history/pages/preview_page.dart';
import 'package:clipshare/features/home/pages/home_page.dart';
import 'package:clipshare/features/licenses/pages/licenses_page.dart';
import 'package:clipshare/features/logs/pages/log_detail_page.dart';
import 'package:clipshare/features/logs/pages/log_page.dart';
import 'package:clipshare/features/qr_scanner/pages/qr_code_scanner_page.dart';
import 'package:clipshare/features/rules/pages/rule_detail.dart';
import 'package:clipshare/features/rules/pages/rules_page.dart';
import 'package:clipshare/features/rules/pages/script_detail.dart';
import 'package:clipshare/features/rules/pages/script_module_detail.dart';
import 'package:clipshare/features/segment_words/pages/segment_words_page.dart';
import 'package:clipshare/features/settings/enums/settings_section.dart';
import 'package:clipshare/features/settings/pages/level2/settings_help_page.dart';
import 'package:clipshare/features/settings/pages/settings_section_content.dart';
import 'package:clipshare/features/splash/pages/splash_page.dart';
import 'package:clipshare/features/update_log/pages/update_log_page.dart';
import 'package:clipshare/features/working_mode_selection/pages/working_mode_selection_page.dart';
import 'package:clipshare/shared/utils/log.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';
import 'route_transition_drain_observer.dart';

/// 弹窗窗口的根路由 location。
const String popupRootLocation = '/';

/// 处理无法匹配的 location：只记录日志并停留在当前页，不替换整页导航栈。
/// 外部 intent 的 data（如 content:// 文件 uri）可能被平台层作为路由信息推入，
/// 这类地址不属于应用路由表，默认错误页会把用户当前界面整体顶掉。
void onUnmatchedLocation(BuildContext context, GoRouterState state, GoRouter router) {
  _handleUnmatchedLocation(
    context,
    state,
    router,
    tag: 'appRouter',
    fallbackLocation: AppRoutes.splash.path,
  );
}

/// 无法匹配 location 的统一处理：已有路由时保持当前页，冷启动无路由时回退到指定兜底页。
void _handleUnmatchedLocation(
  BuildContext context,
  GoRouterState state,
  GoRouter router, {
  required String tag,
  required String fallbackLocation,
}) {
  logger.warn(tag, 'unmatched location: ${state.uri}, error: ${state.error}');
  final delegate = router.routerDelegate;
  // 冷启动时没有可停留的既有路由，回退兜底页避免空白界面
  if (delegate.currentConfiguration.isNotEmpty) {
    return;
  }
  router.go(fallbackLocation);
}

/// 构建主窗口与弹窗窗口共用的路由表。
///
/// [instantTransitions] 为 true 时页面切换不播放路由过渡动画。
List<RouteBase> _buildAppRoutes({bool instantTransitions = false}) {
  /// 生成单个路由；主窗口保留默认页面过渡，弹窗窗口使用无过渡页面。
  GoRoute route({
    required AppRoutes appRoute,
    required GoRouterWidgetBuilder builder,
  }) {
    if (!instantTransitions) {
      return GoRoute(
        path: appRoute.path,
        name: appRoute.name,
        builder: builder,
      );
    }
    return GoRoute(
      path: appRoute.path,
      name: appRoute.name,
      pageBuilder: (context, state) {
        return NoTransitionPage(
          key: state.pageKey,
          name: state.name,
          child: builder(context, state),
        );
      },
    );
  }

  return [
    route(
      appRoute: AppRoutes.splash,
      builder: (context, state) => const SplashPage(),
    ),
    route(
      appRoute: AppRoutes.home,
      builder: (context, state) => const HomePage(),
    ),
    route(
      appRoute: AppRoutes.imagePreview,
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
    if (instantTransitions)
      GoRoute(
        path: AppRoutes.segmentWords.path,
        name: AppRoutes.segmentWords.name,
        pageBuilder: (context, state) {
          final args = state.extra as SegmentWordsRouteArgs;
          return CustomTransitionPage(
            key: state.pageKey,
            name: state.name,
            opaque: false,
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            child: SegmentWordsPage(text: args.text),
            transitionsBuilder: (context, animation, secondaryAnimation, child) => child,
          );
        },
      )
    else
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
    route(
      appRoute: AppRoutes.modifyContent,
      builder: (context, state) {
        final args = state.extra as ModifyContentRouteArgs;
        return ModifyContentPage(history: args.history);
      },
    ),
    route(
      appRoute: AppRoutes.rules,
      builder: (context, state) => const RulesPage(),
    ),
    route(
      appRoute: AppRoutes.ruleDetail,
      builder: (context, state) => const RuleDetail(),
    ),
    route(
      appRoute: AppRoutes.scriptModuleDetail,
      builder: (context, state) => const ScriptModuleDetail(),
    ),
    route(
      appRoute: AppRoutes.scriptDetail,
      builder: (context, state) => const ScriptDetail(),
    ),
    route(
      appRoute: AppRoutes.userGuide,
      builder: (context, state) => const UserGuidePage(),
    ),
    route(
      appRoute: AppRoutes.settingsSection,
      builder: (context, state) {
        // 参数从 location 恢复而非 extra：go_router 整页重建（继承依赖变更清空 page 缓存）时 extra 为 null。
        return SettingsSectionContentPage(
          section: SettingsSection.fromRouteName(state.pathParameters['section']),
          highlightedSearchId: state.uri.queryParameters['searchId'],
        );
      },
    ),
    route(
      appRoute: AppRoutes.authentication,
      builder: (context, state) {
        final args = state.extra as AuthenticationRouteArgs;
        return AuthenticationPage(args: args);
      },
    ),
    route(
      appRoute: AppRoutes.workingModeSelection,
      builder: (context, state) => const WorkingModeSelectionPage(),
    ),
    route(
      appRoute: AppRoutes.qrScanner,
      builder: (context, state) => const QRCodeScannerPage(),
    ),
    route(
      appRoute: AppRoutes.logs,
      builder: (context, state) => const LogPage(),
    ),
    route(
      appRoute: AppRoutes.logDetail,
      builder: (context, state) {
        final args = state.extra as LogDetailRouteArgs;
        return LogDetailPage(file: args.file);
      },
    ),
    route(
      appRoute: AppRoutes.dbEditor,
      builder: (context, state) => const DbEditorPage(),
    ),
    route(
      appRoute: AppRoutes.historySearch,
      builder: (context, state) => const HistorySearchPage(),
    ),
    route(
      appRoute: AppRoutes.licenses,
      builder: (context, state) => const LicensesPage(),
    ),
    route(
      appRoute: AppRoutes.help,
      builder: (context, state) => const SettingsHelpPage(),
    ),
    route(
      appRoute: AppRoutes.updateLog,
      builder: (context, state) => const UpdateLogPage(),
    ),
  ];
}

/// 应用统一路由配置，承接启动页与主控制台之间的切换。
final appRouter = GoRouter(
  navigatorKey: navigatorKey,
  initialLocation: AppRoutes.splash.path,
  onException: onUnmatchedLocation,
  observers: [RouteTransitionDrainObserver()],
  routes: _buildAppRoutes(),
);

/// 为独立弹窗窗口创建路由配置。
///
/// 根路由展示弹窗内容，其余路由与主窗口共用。
GoRouter createPopupRouter({required WidgetBuilder rootBuilder}) {
  return GoRouter(
    initialLocation: popupRootLocation,
    observers: [RouteTransitionDrainObserver()],
    onException: (context, state, router) {
      _handleUnmatchedLocation(
        context,
        state,
        router,
        tag: 'popupRouter',
        fallbackLocation: popupRootLocation,
      );
    },
    routes: [
      GoRoute(
        path: popupRootLocation,
        pageBuilder: (context, state) {
          return NoTransitionPage(
            key: state.pageKey,
            name: state.name,
            child: rootBuilder(context),
          );
        },
      ),
      ..._buildAppRoutes(instantTransitions: true),
    ],
  );
}
