import 'package:flutter_test/flutter_test.dart';
import 'package:jal_sanchar/app/jal_sanchar_app.dart';

void main() {
  testWidgets('Jal Sanchar application starts', (tester) async {
    await tester.pumpWidget(const JalSancharApp());

    expect(find.text('Welcome to Jal Sanchar'), findsOneWidget);
  });
}