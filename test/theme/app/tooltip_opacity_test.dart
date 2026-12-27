import 'package:clipshare/theme/app/app_theme.dart';
import 'package:clipshare_ui/clipshare_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('light and dark themes raise glassBg opacity while preserving cardGlassBg', () {
    final lightColors = lightThemeData.extension<AppColors>()!;
    final darkColors = darkThemeData.extension<AppColors>()!;

    expect(lightColors.glassBg.a, greaterThanOrEqualTo(0.85));
    expect(darkColors.glassBg.a, greaterThanOrEqualTo(0.85));
    expect(lightColors.cardGlassBg.toARGB32(), AppColors.light.cardGlassBg.toARGB32());
    expect(darkColors.cardGlassBg.toARGB32(), AppColors.dark.cardGlassBg.toARGB32());

    final lightTooltipDeco = lightThemeData.tooltipTheme.decoration! as BoxDecoration;
    final darkTooltipDeco = darkThemeData.tooltipTheme.decoration! as BoxDecoration;
    expect(lightTooltipDeco.color?.a, greaterThanOrEqualTo(0.85));
    expect(darkTooltipDeco.color?.a, greaterThanOrEqualTo(0.85));
  });

  testWidgets('CTooltip renders bubble backed by high-opacity glassBg', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: lightThemeData,
        home: const Scaffold(
          body: Center(
            child: CTooltip(
              message: 'Pinned only',
              child: Icon(Icons.push_pin_outlined),
            ),
          ),
        ),
      ),
    );

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: Offset.zero);
    addTearDown(gesture.removePointer);
    await gesture.moveTo(tester.getCenter(find.byIcon(Icons.push_pin_outlined)));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pumpAndSettle();

    expect(find.text('Pinned only'), findsOneWidget);
    final surface = tester.widget<CGlassSurface>(find.byType(CGlassSurface).first);
    final resolvedColor = surface.color ?? lightThemeData.extension<AppColors>()!.resolveGlassBg(true);
    expect(resolvedColor.a, greaterThanOrEqualTo(0.85));
  });
}
