import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:clipshare/app/data/enums/translation_key.dart';
import 'package:clipshare/app/data/models/local_app_info.dart';
import 'package:clipshare/app/data/repository/entity/tables/app_info.dart';
import 'package:clipshare/app/utils/extensions/list_extension.dart';
import 'package:clipshare/app/utils/extensions/number_extension.dart';
import 'package:clipshare/app/utils/extensions/string_extension.dart';
import 'package:clipshare/app/widgets/empty_content.dart';
import 'package:clipshare/app/widgets/loading.dart';
import 'package:clipshare/app/widgets/memory_image_with_not_found.dart';
import 'package:clipshare/app/widgets/rounded_scaffold.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_material_design_icons/flutter_material_design_icons.dart';
import 'package:sliver_sticky_collapsable_panel/utils/sliver_sticky_collapsable_panel_controller.dart';
import 'package:sliver_sticky_collapsable_panel/widgets/sliver_sticky_collapsable_panel.dart';

class AppSelectionPage extends StatefulWidget {
  final bool distinguishSystemApps;
  final int limit;
  final Future<List<LocalAppInfo>> Function() loadAppInfos;
  final String Function(String devId) loadDeviceName;
  final Iterable<String>? selectedIds;
  final void Function(List<LocalAppInfo> selected) onSelectedDone;

  /// 按需加载本地已安装应用的图标字节
  final Future<Uint8List?> Function(String appId)? loadAppIcon;

  const AppSelectionPage({
    super.key,
    this.distinguishSystemApps = false,
    required this.loadAppInfos,
    required this.onSelectedDone,
    this.limit = -1,
    required this.loadDeviceName,
    this.selectedIds,
    this.loadAppIcon,
  });

  @override
  State<StatefulWidget> createState() => _AppSelectionPageState();
}

class _AppSelectionPageState extends State<AppSelectionPage> with SingleTickerProviderStateMixin {
  static final borderRadius = BorderRadius.circular(12.0);
  static const itemPadding = EdgeInsets.symmetric(horizontal: 8, vertical: 8);
  static const checkIcon = IconButton(onPressed: null, icon: Icon(Icons.check_circle, color: Colors.lightBlue));
  static final aniDuration = 200.ms;
  final emptyContent = EmptyContent();
  final appIconBytesCached = <String, Uint8List>{};
  var originAppList = List<LocalAppInfo>.empty(growable: true);
  var searchResultList = List<LocalAppInfo>.empty(growable: true);
  final selected = <String>{}.obs;
  final scrollController = ScrollController();
  late final TabController tabController;
  var loading = true;
  var showSearchTextInput = false;

  List<Tab> get tabs => [Tab(text: TranslationKey.userApp.tr), Tab(text: TranslationKey.systemApp.tr)];

  List<LocalAppInfo> get systemApps => searchResultList.where((item) => item.isSystemApp).toList();

  List<LocalAppInfo> get userApps => searchResultList.where((item) => !item.isSystemApp).toList();

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: tabs.length, vsync: this, initialIndex: 0);
    if (widget.selectedIds != null) {
      selected.addAll(widget.selectedIds!);
    }
    widget.loadAppInfos().then((list) {
      setState(() {
        list.sort((a, b) => a.name.compareTo(b.name));
        originAppList = list;
        searchResultList = list;
        loading = false;
      });
    });
  }

  /// 等待已选中的本地应用图标加载完成，保证返回给调用方的来源信息带图标
  Future<void> _ensureSelectedIcons(List<LocalAppInfo> selectedApps) async {
    final loader = widget.loadAppIcon;
    if (loader == null) {
      return;
    }
    for (var app in selectedApps) {
      if (app.id != 0 || app.iconB64.isNotEmpty) {
        continue;
      }
      try {
        final bytes = await loader(app.appId);
        if (bytes != null && bytes.isNotEmpty) {
          if (app.iconB64.isEmpty) {
            app.iconB64 = base64Encode(bytes);
          }
          appIconBytesCached[app.appId] = bytes;
        }
      } catch (_) {
        // 单个图标加载失败时继续处理其余选中项
      }
    }
  }

  Widget renderAppList(List<LocalAppInfo> list) {
    const defaultSize = MemImageWithNotFound.defaultIconSize;
    if (list.isEmpty) {
      return emptyContent;
    }
    final groups = list.groupBy((item) => item.devId);
    return CustomScrollView(
      controller: scrollController,
      slivers: groups.keys.map((devId) {
        return SliverStickyCollapsablePanel(
          scrollController: scrollController,
          controller: StickyCollapsablePanelController(key: devId),
          headerBuilder: (context, status) {
            final isExpanded = status.isExpanded;
            return Container(
              color: Theme.of(context).colorScheme.inversePrimary,
              child: Padding(
                padding: const EdgeInsetsGeometry.symmetric(horizontal: 5),
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      Expanded(child: Text(widget.loadDeviceName(devId))),
                      AnimatedRotation(duration: aniDuration, turns: isExpanded ? 0 : 0.5, child: const Icon(Icons.expand_more)),
                    ],
                  ),
                ),
              ),
            );
          },
          sliverPanel: SliverList.builder(
            itemCount: groups[devId]!.length,
            itemBuilder: (context, index) {
              final app = groups[devId]![index];
              return SizedBox(
                height: 75,
                child: Card(
                  elevation: 0,
                  child: InkWell(
                    onTap: () {
                      if (widget.limit == 1) {
                        selected.clear();
                        selected.add(app.appId);
                      } else {
                        if (selected.contains(app.appId)) {
                          selected.remove(app.appId);
                        } else {
                          if (widget.limit > 0 && selected.length >= widget.limit) {
                            //达到选择的数量上限
                            return;
                          }
                          selected.add(app.appId);
                        }
                      }
                    },
                    borderRadius: borderRadius,
                    child: Padding(
                      padding: itemPadding,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                _LazyAppIcon(
                                  key: ValueKey('${app.devId}_${app.appId}'),
                                  app: app,
                                  size: defaultSize * 1.5,
                                  cache: appIconBytesCached,
                                  loadAppIcon: widget.loadAppIcon,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Tooltip(
                                        message: app.name,
                                        child: Text(app.name, overflow: TextOverflow.ellipsis, maxLines: 1, style: const TextStyle(fontSize: 18)),
                                      ),
                                      Tooltip(
                                        message: app.appId,
                                        child: Text(app.appId, overflow: TextOverflow.ellipsis, maxLines: 1),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Obx(() => Visibility(visible: selected.contains(app.appId), child: checkIcon)),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        );
      }).toList(),
    );
  }

  Future<void> onRefresh() async {
    setState(() {
      loading = true;
    });
    final list = await widget.loadAppInfos();
    setState(() {
      originAppList = list;
      searchResultList = list;
      loading = false;
    });
  }

  Widget renderBody() {
    if (originAppList.isEmpty) {
      return emptyContent;
    }
    Widget body;
    if (widget.distinguishSystemApps) {
      body = Column(
        children: [
          TabBar(tabs: tabs, controller: tabController),
          Expanded(
            child: TabBarView(
              controller: tabController,
              children: [
                RefreshIndicator(onRefresh: onRefresh, child: renderAppList(userApps)),
                RefreshIndicator(onRefresh: onRefresh, child: renderAppList(systemApps)),
              ],
            ),
          ),
        ],
      );
    } else {
      body = RefreshIndicator(onRefresh: onRefresh, child: renderAppList(searchResultList));
    }
    return body;
  }

  @override
  Widget build(BuildContext context) {
    return RoundedScaffold(
      title: Row(
        children: [
          Expanded(
            child: Visibility(
              visible: showSearchTextInput,
              replacement: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(TranslationKey.selectApplication.tr),
                  IconButton(
                    onPressed: () {
                      setState(() {
                        showSearchTextInput = true;
                      });
                    },
                    icon: const Icon(Icons.search),
                  ),
                ],
              ),
              child: TextField(
                autofocus: true,
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  isDense: true,
                  hintText: TranslationKey.search.tr,
                  hintStyle: const TextStyle(fontSize: 13),
                  border: InputBorder.none,
                  suffixIcon: IconButton(
                    onPressed: () {
                      setState(() {
                        showSearchTextInput = false;
                        searchResultList = originAppList;
                      });
                    },
                    icon: const Icon(Icons.clear),
                  ),
                ),
                onChanged: (text) {
                  setState(() {
                    searchResultList = originAppList.where((appInfo) {
                      if (appInfo.appId.containsIgnoreCase(text)) {
                        return true;
                      }
                      return appInfo.name.containsIgnoreCase(text);
                    }).toList();
                  });
                },
              ),
            ),
          ),
          Tooltip(
            message: TranslationKey.confirm.tr,
            child: Obx(
              () => IconButton(
                onPressed: selected.isEmpty
                    ? null
                    : () async {
                        final result = originAppList.where((item) => selected.contains(item.appId)).toList(growable: false);
                        await _ensureSelectedIcons(result);
                        if (!mounted) {
                          return;
                        }
                        widget.onSelectedDone(result);
                        Get.back();
                      },
                icon: const Icon(Icons.check),
              ),
            ),
          ),
        ],
      ),
      icon: const Icon(MdiIcons.listBoxOutline),
      child: Visibility(
        visible: !loading,
        replacement: const Loading(
          width: 40,
        ),
        child: renderBody(),
      ),
    );
  }
}

/// 列表项图标：只在真正挂载时按需加载本地应用图标
class _LazyAppIcon extends StatefulWidget {
  final LocalAppInfo app;
  final double size;
  final Map<String, Uint8List> cache;
  final Future<Uint8List?> Function(String appId)? loadAppIcon;

  const _LazyAppIcon({
    super.key,
    required this.app,
    required this.size,
    required this.cache,
    this.loadAppIcon,
  });

  @override
  State<_LazyAppIcon> createState() => _LazyAppIconState();
}

class _LazyAppIconState extends State<_LazyAppIcon> {
  Uint8List? _iconBytes;
  bool _requested = false;

  @override
  void initState() {
    super.initState();
    _initIcon();
  }

  @override
  void didUpdateWidget(covariant _LazyAppIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.app.appId != widget.app.appId) {
      _iconBytes = null;
      _requested = false;
      _initIcon();
    }
  }

  void _initIcon() {
    final app = widget.app;
    if (app.id != 0) {
      _iconBytes = app.iconBytes;
      return;
    }
    if (app.iconB64.isNotEmpty) {
      _iconBytes = widget.cache.putIfAbsent(app.appId, () => base64Decode(app.iconB64));
      return;
    }
    _iconBytes = widget.cache[app.appId];
    if (_iconBytes == null) {
      _requestIcon();
    }
  }

  void _requestIcon() {
    final loader = widget.loadAppIcon;
    if (loader == null || _requested) {
      return;
    }
    _requested = true;
    unawaited(_loadIcon(loader));
  }

  Future<void> _loadIcon(Future<Uint8List?> Function(String appId) loader) async {
    try {
      final bytes = await loader(widget.app.appId);
      if (bytes != null && bytes.isNotEmpty) {
        if (widget.app.iconB64.isEmpty) {
          widget.app.iconB64 = base64Encode(bytes);
        }
        widget.cache[widget.app.appId] = bytes;
        if (mounted) {
          setState(() {
            _iconBytes = bytes;
          });
        }
      }
    } catch (_) {
      // 图标加载失败时保留占位，不阻断列表展示
    }
  }

  @override
  Widget build(BuildContext context) {
    final iconBytes = _iconBytes;
    if (iconBytes == null) {
      return SizedBox(width: widget.size, height: widget.size);
    }
    return MemImageWithNotFound(bytes: iconBytes, width: widget.size, height: widget.size);
  }
}
