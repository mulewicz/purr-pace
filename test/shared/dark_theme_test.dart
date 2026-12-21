import 'package:flutter_test/flutter_test.dart';
import 'package:health_tracker_ui/app/theme.dart';
import 'package:health_tracker_ui/widgets/common.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('dark theme reaches shared pages and cards', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildAppTheme(brightness: Brightness.dark),
        home: const AppPage(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: SoftCard(child: Text('Dark card')),
          ),
        ),
      ),
    );

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(scaffold.backgroundColor, const Color(0xFF111116));

    final cardContainer = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(SoftCard),
            matching: find.byType(Container),
          )
          .first,
    );
    final decoration = cardContainer.decoration! as BoxDecoration;
    expect(decoration.color, const Color(0xFF202027));

    expect(
      Theme.of(tester.element(find.text('Dark card'))).brightness,
      Brightness.dark,
    );
  });
}
