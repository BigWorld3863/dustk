import 'package:dustk/app/dustk_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('shows the dust dashboard shell', (tester) async {
    await tester.pumpWidget(const DustkApp());
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('DUSTK FIELD MONITOR'), findsOneWidget);
    expect(find.text('/proc/dustk/current_state'), findsOneWidget);
    expect(find.text('MASK_REQUIRED'), findsOneWidget);
    expect(find.textContaining('나쁨'), findsWidgets);
    expect(find.text('미세먼지'), findsOneWidget);
    expect(find.text('초미세먼지'), findsOneWidget);
    expect(find.text('FIELD LOG'), findsOneWidget);
  });
}
