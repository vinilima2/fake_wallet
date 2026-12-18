import 'package:fake_wallet/database.dart';
import 'package:fake_wallet/screens/expenses_tab.dart';
import 'package:fake_wallet/screens/investments_tab.dart';
import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';

class Home extends StatefulWidget {
  final AppDatabase database;

  const Home({super.key, required this.database});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _selectedIndex = 0;
  final GlobalKey<ExpensesTabState> _expensesTabKey =
      GlobalKey<ExpensesTabState>();
  bool _hasExpenses = false;
  bool _hideValues = true;

  @override
  Widget build(BuildContext context) {
    final defaultColorScheme = Theme.of(context).colorScheme;
    final localizations = AppLocalizations.of(context)!;
    final isExpensesTab = _selectedIndex == 0;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: defaultColorScheme.onSurface,
        title: Text(
          'Fake Wallet',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: defaultColorScheme.surface,
          ),
        ),
        actions: [
          IconButton(
            key: const Key('toggle_visibility_button'),
            tooltip: _hideValues
                ? localizations.showValues
                : localizations.hideValues,
            onPressed: () {
              setState(() {
                _hideValues = !_hideValues;
              });
            },
            icon: Icon(
              _hideValues ? Icons.visibility_off : Icons.visibility,
              color: defaultColorScheme.surface,
            ),
          ),
          if (isExpensesTab) ...[
            TextButton(
              key: const Key('call_add_expense'),
              onPressed: () {
                _expensesTabKey.currentState?.openAddExpenseDialog();
              },
              child: Icon(
                Icons.add,
                color: defaultColorScheme.surface,
                size: 30,
              ),
            ),
            if (_hasExpenses)
              TextButton(
                onPressed: () async {
                  await _expensesTabKey.currentState?.exportExpenses();
                },
                child: Icon(
                  Icons.share,
                  size: 22,
                  color: defaultColorScheme.surface,
                ),
              ),
          ],
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          ExpensesTab(
            key: _expensesTabKey,
            database: widget.database,
            hideValues: _hideValues,
            onHasExpensesChanged: (hasExpenses) {
              if (_hasExpenses != hasExpenses) {
                setState(() {
                  _hasExpenses = hasExpenses;
                });
              }
            },
          ),
          InvestmentsTab(
            database: widget.database,
            hideValues: _hideValues,
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        backgroundColor: defaultColorScheme.onSurface,
        selectedItemColor: defaultColorScheme.surface,
        unselectedItemColor: defaultColorScheme.surface.withValues(alpha: 0.7),
        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.receipt_long, key: Key('expenses_tab')),
            label: localizations.expense,
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.trending_up, key: Key('investments_tab')),
            label: localizations.investments,
          ),
        ],
      ),
    );
  }
}
