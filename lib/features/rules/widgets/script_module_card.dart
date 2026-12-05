import 'package:clipshare/core/database/app_database.dart';
import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/shared/extensions/number_extension.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/material.dart';

class ScriptModuleCard extends StatelessWidget {
  final ScriptModule scriptModule;
  final VoidCallback onTap;
  final VoidCallback onDeleteTap;
  final bool isActive;

  static final _borderRadius = BorderRadius.circular(12.0);

  const ScriptModuleCard({
    super.key,
    required this.scriptModule,
    required this.onTap,
    required this.onDeleteTap,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final duration = 200.ms;
    return Card(
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 4),
      child: InkWell(
        mouseCursor: SystemMouseCursors.click,
        onTap: onTap,
        borderRadius: BorderRadius.circular(12.0),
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
                Icon(
                  scriptModule.language.icon,
                  color: Colors.blueGrey,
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
                          color: isActive ? Colors.blueGrey : Theme.of(context).textTheme.bodyMedium!.color,
                          fontWeight: isActive ? FontWeight.bold : null,
                        ),
                        child: Text(scriptModule.displayName),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        scriptModule.moduleName,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                CTooltip(
                  message: l10n.delete,
                  child: IconButton(
                    onPressed: onDeleteTap,
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
