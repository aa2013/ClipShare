import 'package:clipshare/l10n/l10n.dart';
import 'package:clipshare/shared/extensions/string_extension.dart';
import 'package:clipshare/shared/models/rule/rule_exec_result.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:material_ui/material_ui.dart';

class RuleResultHighLight extends StatelessWidget {
  final RuleExecResult result;
  final double fontSize;

  const RuleResultHighLight({
    super.key,
    required this.result,
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    final baseStyle = TextStyle(
      color: const Color(0xff383a42),
      fontSize: fontSize,
      height: 1.4,
      fontFamily: 'monospace',
    );
    const emptyLine = TextSpan(text: '\n');

    final r = result.result;
    return SizedBox(
      width: double.infinity,
      child: CSelectableText.rich(
        TextSpan(
          style: baseStyle,
          children: [
            TextSpan(
              text: '${l10n.result}: ',
              style: const TextStyle(color: Color(0xffA0A1A7)),
            ),
            TextSpan(
              text: (result.success ? l10n.success : l10n.failed).toUpperCase(),
              style: TextStyle(
                color: result.success ? const Color(0xff50A14F) : const Color(0xffE06C75),
                fontWeight: FontWeight.bold,
              ),
            ),
            emptyLine,
            if (!result.success) ...[
              TextSpan(
                text: '${l10n.error.upperFirst}: ',
                style: const TextStyle(color: Color(0xffE06C75)),
              ),
              TextSpan(
                text: result.errorMsg ?? '',
                style: const TextStyle(color: Color(0xffE06C75)),
              ),
              emptyLine,
            ],
            if (result.success) ...[
              if (r?.title != null) ...[
                TextSpan(
                  text: '${l10n.title.upperFirst}: ',
                  style: const TextStyle(color: Color(0xffC678DD)),
                ),
                TextSpan(
                  text: r?.title ?? '',
                ),
                emptyLine,
              ],
              TextSpan(
                text: '${l10n.content.upperFirst}: ',
                style: const TextStyle(color: Color(0xff61AFEF)),
              ),
              TextSpan(
                text: r?.content ?? '',
              ),
              emptyLine,
              TextSpan(
                text: '${l10n.extracted.upperFirst}: ',
                style: const TextStyle(color: Color(0xffE5C07B)),
              ),
              TextSpan(
                text: r?.extractedContent ?? '',
              ),
              emptyLine,
              TextSpan(
                text: '${l10n.tags.upperFirst}: ',
                style: const TextStyle(color: Color(0xff56B6C2)),
              ),
              if (r != null && r.tags.isNotEmpty)
                ...r.tags.map(
                  (tag) => TextSpan(
                    text: '[$tag] ',
                    style: const TextStyle(color: Color(0xff56B6C2)),
                  ),
                )
              else
                const TextSpan(text: ''),
              emptyLine,
              TextSpan(
                text: '${l10n.flags.upperFirst}: ',
                style: const TextStyle(color: Color(0xffA0A1A7)),
              ),
              if (r?.isFinalRule == true)
                TextSpan(
                  text: '[${l10n.finalRule.toUpperCase()}] ',
                  style: const TextStyle(color: Color(0xff98C379)),
                ),
              if (r?.isDropped == true)
                TextSpan(
                  text: '[${l10n.dropped.toUpperCase()}] ',
                  style: const TextStyle(color: Color(0xffE06C75)),
                ),
              if (r?.isSyncDisabled == true)
                TextSpan(
                  text: '[${l10n.syncDisabled.replaceAll(' ', '_').toUpperCase()}] ',
                  style: const TextStyle(color: Color(0xffD19A66)),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
