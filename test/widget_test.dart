import 'package:fake_wallet/database.dart';
import 'package:fake_wallet/screens/home.dart';
import 'package:fake_wallet/screens/investments_tab.dart';
import 'package:fake_wallet/utils/quote_service.dart';
import 'package:fake_wallet/widgets/db.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fake_wallet/l10n/app_localizations.dart';
import 'package:loader_overlay/loader_overlay.dart';

class _FakeQuoteService extends QuoteService {
  @override
  Future<MarketQuotes> fetchQuotes() async {
    return const MarketQuotes(btcBrl: 500000.0, usdBrl: 6.0);
  }
}

void main() {
  Future<Widget> getDefaultWidget() async {
    final database = AppDatabase();
    return MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: LoaderOverlay(
        overlayColor: const Color.fromARGB(68, 187, 187, 184),
        child: Db(
            appDatabase: database,
            child: Builder(
              builder: (BuildContext innerContext) {
                return Home(database: database);
              },
            )),
      ),
    );
  }

  testWidgets('Confirm loaded application', (WidgetTester widgetTester) async {
    await widgetTester.pumpWidget(await getDefaultWidget());
    await widgetTester.pumpAndSettle();
    final finder = find.text('Fake Wallet');
    expect(finder, findsOneWidget);
  });

  testWidgets('Open Expense Modal', (WidgetTester widgetTester) async {
    await widgetTester.pumpWidget(await getDefaultWidget());
    Finder modalFinder = find.byKey(const Key('expense_form'));
    expect(modalFinder, findsNothing);
    final buttonNewExpense = find.byKey(const Key('call_add_expense'));
    await widgetTester.tap(buttonNewExpense);
    await widgetTester.pumpAndSettle();
    modalFinder = find.byKey(const Key('expense_form'));
    expect(modalFinder, findsOneWidget);
  });

  testWidgets('Create a new expense', (WidgetTester widgetTester) async {
    await widgetTester.pumpWidget(await getDefaultWidget());
    final buttonNewExpense = find.byKey(const Key('call_add_expense'));
    await widgetTester.tap(buttonNewExpense);
    await widgetTester.pumpAndSettle();
    await widgetTester.enterText(
        find.byKey(const Key('title')), 'Flutter title text');
    await widgetTester.pumpAndSettle();
    await widgetTester.enterText(
        find.byKey(const Key('name')), 'Flutter name text');
    await widgetTester.pumpAndSettle();
    await widgetTester.enterText(find.byKey(const Key('value')), '250');
    await widgetTester.pumpAndSettle();
    await widgetTester.enterText(
        find.byKey(const Key('expenseDate')), '01/01/1999');
    await widgetTester.pumpAndSettle();
    await widgetTester.tap(find.byKey(const Key('category')));
    await widgetTester.pumpAndSettle();
    // await widgetTester.tap(find.textContaining('Ener').first); Think how test it
    // await widgetTester.pumpAndSettle();
    await widgetTester.tap(find.byKey(const Key('saveButton')));
  });

  testWidgets('Switch between Expenses and Investments tabs',
      (WidgetTester widgetTester) async {
    await widgetTester.pumpWidget(await getDefaultWidget());
    await widgetTester.pumpAndSettle();

    expect(find.byKey(const Key('expenses_tab')), findsOneWidget);
    expect(find.byKey(const Key('investments_tab')), findsOneWidget);
    expect(find.byKey(const Key('call_add_expense')), findsOneWidget);

    await widgetTester.tap(find.byKey(const Key('investments_tab')));
    await widgetTester.pumpAndSettle();

    expect(find.byKey(const Key('call_add_expense')), findsNothing);
    expect(find.text('Investments'), findsNWidgets(2));
  });

  testWidgets('Investments tab calculates BTC, USD, and total in BRL',
      (WidgetTester widgetTester) async {
    final database = AppDatabase();
    await widgetTester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: InvestmentsTab(
            database: database,
            quoteService: _FakeQuoteService(),
            hideValues: false,
          ),
        ),
      ),
    );
    await widgetTester.pumpAndSettle();

    expect(find.text('Bitcoin (BTC)'), findsOneWidget);
    expect(find.text('Dollar (USD)'), findsOneWidget);
    expect(find.text('Investments (BRL)'), findsOneWidget);
    expect(find.text('Total Investments'), findsOneWidget);

    await widgetTester.tap(find.byKey(const Key('edit_btc')));
    await widgetTester.pumpAndSettle();
    await widgetTester.enterText(
        find.byKey(const Key('investment_input_field')), '0.5');
    await widgetTester.tap(find.byKey(const Key('investment_save_button')));
    await widgetTester.pumpAndSettle();

    await widgetTester.tap(find.byKey(const Key('edit_usd')));
    await widgetTester.pumpAndSettle();
    await widgetTester.enterText(
        find.byKey(const Key('investment_input_field')), '100');
    await widgetTester.tap(find.byKey(const Key('investment_save_button')));
    await widgetTester.pumpAndSettle();

    await widgetTester.tap(find.byKey(const Key('edit_other_investments')));
    await widgetTester.pumpAndSettle();
    await widgetTester.enterText(
        find.byKey(const Key('investment_input_field')), '1000');
    await widgetTester.tap(find.byKey(const Key('investment_save_button')));
    await widgetTester.pumpAndSettle();

    expect(find.text('R\$\u00A0250.000,00'), findsOneWidget);
    expect(find.text('R\$\u00A0600,00'), findsOneWidget);
    expect(find.text('R\$\u00A01.000,00'), findsOneWidget);
    expect(find.text('R\$\u00A0251.600,00'), findsOneWidget);
  });

  testWidgets('Eye button hides values by default and toggles visibility',
      (WidgetTester widgetTester) async {
    await widgetTester.pumpWidget(await getDefaultWidget());
    await widgetTester.pumpAndSettle();

    expect(find.byKey(const Key('toggle_visibility_button')), findsOneWidget);
    expect(find.byIcon(Icons.visibility_off), findsOneWidget);
    expect(find.text('••••••'), findsOneWidget);

    await widgetTester.tap(find.byKey(const Key('toggle_visibility_button')));
    await widgetTester.pumpAndSettle();

    expect(find.byIcon(Icons.visibility), findsOneWidget);
    expect(find.text('••••••'), findsNothing);
  });
}
