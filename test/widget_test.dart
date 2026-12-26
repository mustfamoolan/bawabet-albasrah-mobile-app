import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bawabet_mobile/main.dart';

void main() {
  testWidgets('BawabetMobileApp boots inside ProviderScope', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: BawabetMobileApp(),
      ),
    );
    await tester.pump();
    expect(find.byType(BawabetMobileApp), findsOneWidget);
  });
}
