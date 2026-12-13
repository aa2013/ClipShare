import 'package:clipshare/core/settings/material/material_effects_settings.dart';
import 'package:clipshare/shared/extensions/context_extension.dart';
import 'package:clipshare/theme/app/material_effects_scope.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('按偏好覆盖材质效果开关，并保留其它主题扩展', (tester) async {
    late CMaterialConfig material;
    late AppColors colors;
    await tester.pumpWidget(
      MaterialApp(
        theme: CTheme.light(),
        home: AppMaterialEffectsScope(
          settings: const MaterialEffectsSettings(
            useBlur: false,
            useGradient: false,
          ),
          child: Builder(
            builder: (context) {
              material = context.currentTheme.extension<CMaterialConfig>()!;
              colors = context.appColors;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );

    expect(material.resolveBlur(null), isFalse);
    expect(material.resolveGradient(null), isFalse);
    // 模糊强度等其余材质参数保持主题原值。
    expect(material.glassSigma, CMaterialConfig.standard.glassSigma);
    // 非材质主题扩展未被替换。
    expect(colors, same(AppColors.light));
  });
}
