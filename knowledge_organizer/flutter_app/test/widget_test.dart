import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:knowledge_organizer/app.dart';

void main() {
  testWidgets('App loads smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: KnowledgeOrganizerApp()),
    );
    expect(find.byType(KnowledgeOrganizerApp), findsOneWidget);
  });
}