import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:rootsroutes/main.dart';

void main() {
  testWidgets('App boots to splash', (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: RootsRoutesApp()));
    expect(find.text('Roots & Routes'), findsOneWidget);
    await tester.pumpAndSettle();
  });
}
