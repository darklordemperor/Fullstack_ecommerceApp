import 'package:ecommerce_frontend/core/theme/app_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('light and dark themes animate without text style assertions', (tester) async {
    var themeMode = ThemeMode.light;
    late StateSetter updateTheme;

    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) {
          updateTheme = setState;
          return MaterialApp(
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: themeMode,
            home: const Scaffold(
              body: Center(child: Text('Theme transition')),
            ),
          );
        },
      ),
    );

    updateTheme(() => themeMode = ThemeMode.dark);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
  });
}
