import 'package:flutter_test/flutter_test.dart';
import 'package:claypresso_owner/main.dart';

void main() {
  testWidgets('Claypresso Owner app boots', (WidgetTester tester) async {
    await tester.pumpWidget(const ClaypressoOwnerApp());
    expect(find.byType(ClaypressoOwnerApp), findsOneWidget);
  });
}
