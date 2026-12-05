import 'package:clipshare/core/constants/app_constants.dart';
import 'package:clipshare/features/history/widgets/app_icon.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/enums/rule/rule_trigger.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/rule/rule_item.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

class RuleCard extends StatelessWidget {
  final RuleItem rule;
  final int? orderedIndex;
  final ValueChanged<bool> onEnabledChanged;
  final ValueChanged<bool>? onSelectedChanged;
  final GestureTapCallback onTap;
  final GestureLongPressCallback? onLongPress;
  final bool selectMode;
  final bool disabledDrag;
  final bool selected;
  final bool isActive;
  final bool showDragTooltip;
  static final _borderRadius = BorderRadius.circular(12.0);

  const RuleCard({
    super.key,
    required this.rule,
    required this.onEnabledChanged,
    required this.onTap,
    this.onLongPress,
    this.selectMode = false,
    this.selected = false,
    this.onSelectedChanged,
    this.orderedIndex,
    this.isActive = false,
    this.disabledDrag = false,
    this.showDragTooltip = true,
  });

  @override
  Widget build(BuildContext context) {
    IconData icon = Icons.tag;
    final duration = 200.ms;
    String tooltip = l10n.unknown;
    switch (rule.trigger) {
      case RuleTrigger.onCopy:
        icon = Icons.text_snippet_outlined;
        tooltip = l10n.triggerOnCopy;
        break;
      case RuleTrigger.onNotification:
        icon = Icons.notifications_active_outlined;
        tooltip = l10n.triggerOnNotification;
        break;
      case RuleTrigger.onSms:
        icon = Icons.sms_outlined;
        tooltip = l10n.triggerOnSms;
        break;
    }
    return SizedBox(
      child: Card(
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
        child: InkWell(
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: _borderRadius,
          child: AnimatedContainer(
            duration: duration,
            decoration: BoxDecoration(
              border: Border.all(
                color: isActive ? Colors.blueGrey : Colors.transparent,
                width: 2,
              ),
              borderRadius: _borderRadius,
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Row(
                    children: [
                      Visibility(
                        visible: selectMode,
                        child: Checkbox(
                          value: selected,
                          onChanged: (v) {
                            onSelectedChanged?.call(v ?? false);
                          },
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CTooltip(
                              message: tooltip,
                              child: Icon(
                                icon,
                                size: 14,
                                color: Colors.blueGrey,
                              ),
                            ),
                            const SizedBox(width: 2),
                            AnimatedDefaultTextStyle(
                              duration: duration,
                              style: context.defaultTextStyle.copyWith(
                                color: isActive ? Colors.blueGrey : Theme.of(context).textTheme.bodyMedium!.color,
                                fontWeight: isActive ? FontWeight.bold : null,
                              ),
                              child: Text(rule.name),
                            )
                          ],
                        ),
                        const SizedBox(height: 2),
                        Wrap(
                          children: [
                            Text(
                              '${l10n.source}: ',
                              style: const TextStyle(color: Colors.grey),
                            ),
                            for (var appId in rule.sources)
                              Container(
                                margin: const EdgeInsets.only(right: 2, bottom: 2),
                                child: AppIcon(
                                  appId: appId,
                                  iconSize: appIconSize,
                                ),
                              ),
                            if (rule.sources.isEmpty)
                              Text(
                                l10n.all,
                                style: const TextStyle(color: Colors.blueGrey, fontWeight: FontWeight.bold),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Row(
                    children: [
                      Transform.scale(
                        scale: 0.8,
                        child: Switch(
                          value: rule.enabled,
                          padding: EdgeInsets.zero,
                          onChanged: selectMode ? null : (checked) => onEnabledChanged(checked),
                        ),
                      ),
                      if (orderedIndex != null)
                        ReorderableDragStartListener(
                          index: orderedIndex!,
                          child: Visibility(
                            visible: selectMode,
                            replacement: CTooltip(
                              message: showDragTooltip
                                  ? (disabledDrag ? l10n.ruleCardDragDisabledTooltip : l10n.ruleCardDragTooltip)
                                  : null,
                              child: IconButton(
                                mouseCursor: disabledDrag ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
                                onPressed: disabledDrag ? null : () {},
                                icon: const Icon(Icons.drag_indicator),
                                padding: EdgeInsets.zero,
                              ),
                            ),
                            child: const SizedBox.shrink(),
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
    );
  }
}
