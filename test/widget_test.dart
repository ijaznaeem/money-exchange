import 'package:flutter_test/flutter_test.dart';
import 'package:akmal_money_transfer/main.dart';
import 'package:akmal_money_transfer/src/localization.dart';

void main() {
  testWidgets('app can be created', (tester) async {
    final language = await LanguageController.load();
    await tester.pumpWidget(AkmalExchangeApp(language: language));
    expect(find.text('Akmal Currency Exchange'), findsOneWidget);
  });
}
