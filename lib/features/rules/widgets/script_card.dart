import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare/shared/models/script/script_item.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

/// 脚本管理列表卡片：展示名称、描述与类型摘要，提供启用与删除入口。
class ScriptCard extends StatelessWidget {
  final ScriptItem script;
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onDeleteTap;

  /// 启用开关变更回调；未保存草稿不允许直接切换。
  final CSwitchChanged? onEnabledChanged;

  static final _borderRadius = BorderRadius.circular(12.0);

  const ScriptCard({
    super.key,
    required this.script,
    required this.onTap,
    required this.onDeleteTap,
    this.onEnabledChanged,
    this.isActive = false,
  });

  /// 卡片副标题：优先描述，缺失时展示适用类型列表。
  String _subtitle() {
    if (script.description.trim().isNotEmpty) {
      return script.description.trim();
    }
    final labels = script.supportedTypes.map((type) => type.label).toList();
    return labels.join(' / ');
  }

  @override
  Widget build(BuildContext context) {
    final duration = 200.ms;
    final subtitle = _subtitle();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: CCard(
        padding: CCardPadding.none,
        borderRadius: _borderRadius,
        onTap: onTap,
        child: AnimatedContainer(
          duration: duration,
          decoration: BoxDecoration(
            border: Border.all(
              color: isActive ? Colors.blueGrey : Colors.transparent,
              width: 2,
            ),
            borderRadius: _borderRadius,
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(
                Icons.auto_fix_high_rounded,
                color: script.enabled ? Colors.blueGrey : Colors.grey,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedDefaultTextStyle(
                      duration: duration,
                      style: context.defaultTextStyle.copyWith(
                        fontSize: 17,
                        color: isActive
                            ? Colors.blueGrey
                            : context.textTheme.bodyMedium!.color,
                        fontWeight: isActive ? FontWeight.bold : null,
                      ),
                      child: Text(
                        script.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 2),
                    if (subtitle.isNotEmpty)
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                  ],
                ),
              ),
              CSwitch(
                value: script.enabled,
                onChanged: script.isNewData ? null : onEnabledChanged,
              ),
              CIconButton(
                size: .md,
                tone: .danger,
                tooltip: l10n.delete,
                onPressed: onDeleteTap,
                icon: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
