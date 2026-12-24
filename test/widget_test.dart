import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/app/jal_sanchar_app.dart';
import 'package:jal_sanchar/features/start/start_screen.dart';

void main() {
  testWidgets('opens with the start screen, then the welcome screen', (
    tester,
  ) async {
    await tester.pumpWidget(const JalSancharApp());
    expect(find.byType(StartScreen), findsOneWidget);
    expect(find.text('Jal Sanchar'), findsOneWidget);
    expect(find.textContaining('Designed and developed by'), findsNothing);

    await tester.pump(StartScreen.duration);
    await tester.pumpAndSettle();
    expect(find.text('Citizen'), findsOneWidget);
    expect(find.text('Official'), findsOneWidget);
  });
}
