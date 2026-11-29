import 'package:dustk/app/dustk_app.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('shows the dust dashboard shell', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const DustkApp());
    for (
      var tick = 0;
      tick < 60 && find.text('DUSTK FIELD MONITOR').evaluate().isEmpty;
      tick++
    ) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();

    expect(find.text('DUSTK FIELD MONITOR'), findsOneWidget);
    expect(find.text('/proc/dustk/current_state'), findsOneWidget);
    expect(find.text('NORMAL_WATCH'), findsOneWidget);
    expect(find.textContaining('보통'), findsWidgets);
    expect(find.text('미세먼지'), findsOneWidget);
    expect(find.text('초미세먼지'), findsOneWidget);
    expect(find.text('FIELD LOG'), findsOneWidget);
  });
}
