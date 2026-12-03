import 'package:flutter_test/flutter_test.dart';
import 'package:serveeasy_ios/app.dart';

void main() {
  testWidgets('app boots to splash', (tester) async {
    await tester.pumpWidget(const ServeEasyApp());
    await tester.pumpAndSettle();
    expect(find.text('ServeEasy'), findsOneWidget);
  });
}
