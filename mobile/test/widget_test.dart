import 'package:flutter_test/flutter_test.dart';

import 'package:kanha_ai/main.dart';

void main() {
  testWidgets('KanhaApp renders email/password auth without age', (WidgetTester tester) async {
    await tester.pumpWidget(const KanhaApp());

    expect(find.text('Kanha AI'), findsOneWidget);
    expect(find.text('YOUR GITA COMPANION'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Password'), findsOneWidget);
    expect(find.text('Age'), findsNothing);
    expect(find.text('Begin with Kanha AI'), findsOneWidget);

    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();
    expect(find.text('Forgot password?'), findsOneWidget);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    expect(find.text('Choose your language'), findsOneWidget);
    expect(find.text('हिन्दी'), findsOneWidget);
    expect(find.text('ગુજરાતી'), findsOneWidget);

    await tester.tap(find.text('ગુજરાતી'));
    await tester.pumpAndSettle();
    expect(find.text('ગુજરાતી'), findsOneWidget);
  });
}
