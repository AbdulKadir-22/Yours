import 'package:yours/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('JournalApp builds without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: JournalApp()));
    await tester.pump();
    expect(find.byType(JournalApp), findsOneWidget);
  });
}
