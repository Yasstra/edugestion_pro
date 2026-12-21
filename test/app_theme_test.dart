import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_classe_pro/core/theme/app_theme.dart';
import 'package:gestion_classe_pro/core/widgets/brand_mark.dart';

void main() {
  test('light theme keeps accessible brand colors and Material 3', () {
    final theme = AppTheme.light;

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, AppTheme.primary);
    expect(theme.colorScheme.secondary, AppTheme.secondary);
    expect(theme.scaffoldBackgroundColor, AppTheme.canvas);
  });

  testWidgets('book-and-spark brand mark paints without errors', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: BrandMark())),
      ),
    );

    expect(find.byType(BrandMark), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
