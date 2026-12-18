import 'package:drift/drift.dart' show Value;
import 'package:fake_wallet/database.dart';
import 'package:fake_wallet/utils/quote_service.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../l10n/app_localizations.dart';

class InvestmentsTab extends StatefulWidget {
  final AppDatabase database;
  final QuoteService? quoteService;
  final bool hideValues;

  const InvestmentsTab({
    super.key,
    required this.database,
    this.quoteService,
    this.hideValues = true,
  });

  @override
  State<InvestmentsTab> createState() => _InvestmentsTabState();
}

class _InvestmentsTabState extends State<InvestmentsTab> {
  late final QuoteService _quoteService;

  int? _investmentId;
  double _btcAmount = 0.0;
  double _usdAmount = 0.0;
  double _otherInvestments = 0.0;

  double? _btcBrlRate;
  double? _usdBrlRate;
  bool _isLoadingQuotes = false;
  String? _quoteError;

  final NumberFormat _brlFormat = NumberFormat.currency(
    locale: 'pt_BR',
    symbol: 'R\$',
    decimalDigits: 2,
  );

  @override
  void initState() {
    super.initState();
    _quoteService = widget.quoteService ?? QuoteService();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([
      _loadSavedInvestments(),
      _fetchQuotes(),
    ]);
  }

  Future<void> _loadSavedInvestments() async {
    final rows = await widget.database.select(widget.database.investment).get();
    if (!mounted) return;
    if (rows.isEmpty) {
      final insertedId = await widget.database
          .into(widget.database.investment)
          .insert(const InvestmentCompanion());
      if (!mounted) return;
      setState(() {
        _investmentId = insertedId;
      });
    } else {
      final row = rows.first;
      setState(() {
        _investmentId = row.id;
        _btcAmount = row.btcAmount;
        _usdAmount = row.usdAmount;
        _otherInvestments = row.otherInvestments;
      });
    }
  }

  Future<void> _saveInvestments({
    double? btcAmount,
    double? usdAmount,
    double? otherInvestments,
  }) async {
    final nextBtc = btcAmount ?? _btcAmount;
    final nextUsd = usdAmount ?? _usdAmount;
    final nextOther = otherInvestments ?? _otherInvestments;

    setState(() {
      _btcAmount = nextBtc;
      _usdAmount = nextUsd;
      _otherInvestments = nextOther;
    });

    final id = _investmentId;
    if (id != null) {
      await (widget.database.update(widget.database.investment)
            ..where((tbl) => tbl.id.equals(id)))
          .write(
        InvestmentCompanion(
          btcAmount: Value(nextBtc),
          usdAmount: Value(nextUsd),
          otherInvestments: Value(nextOther),
        ),
      );
    } else {
      final insertedId =
          await widget.database.into(widget.database.investment).insert(
                InvestmentCompanion(
                  btcAmount: Value(nextBtc),
                  usdAmount: Value(nextUsd),
                  otherInvestments: Value(nextOther),
                ),
              );
      if (mounted) {
        setState(() {
          _investmentId = insertedId;
        });
      }
    }
  }

  Future<void> _fetchQuotes() async {
    if (!mounted) return;
    setState(() {
      _isLoadingQuotes = true;
      _quoteError = null;
    });

    try {
      final quotes = await _quoteService.fetchQuotes();
      if (!mounted) return;
      setState(() {
        _btcBrlRate = quotes.btcBrl;
        _usdBrlRate = quotes.usdBrl;
        _isLoadingQuotes = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingQuotes = false;
        _quoteError = AppLocalizations.of(context)!.quoteError;
      });
    }
  }

  String _formatBtc(double amount) {
    final fixed = amount.toStringAsFixed(8);
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  Future<void> _showEditDialog({
    required String title,
    required double initialValue,
    required int maxDecimals,
    required ValueChanged<double> onSave,
  }) async {
    final localizations = AppLocalizations.of(context)!;
    final defaultColorScheme = Theme.of(context).colorScheme;
    final formKey = GlobalKey<FormState>();
    final controller = TextEditingController(
      text: initialValue == 0
          ? ''
          : initialValue
              .toStringAsFixed(maxDecimals)
              .replaceFirst(RegExp(r'\.?0+$'), ''),
    );

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: defaultColorScheme.onSecondary,
          title: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: defaultColorScheme.onSurface,
              fontSize: 20,
            ),
          ),
          content: Form(
            key: formKey,
            child: TextFormField(
              key: const Key('investment_input_field'),
              controller: controller,
              autofocus: true,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: localizations.value,
                border: const OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return localizations.validateMessage;
                }
                final normalized = value.trim().replaceAll(',', '.');
                final parsed = double.tryParse(normalized);
                if (parsed == null || parsed < 0) {
                  return localizations.invalidNumber;
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(localizations.cancel),
            ),
            ElevatedButton(
              key: const Key('investment_save_button'),
              onPressed: () {
                if (formKey.currentState?.validate() ?? false) {
                  final normalized =
                      controller.text.trim().replaceAll(',', '.');
                  final parsed = double.parse(normalized);
                  Navigator.of(dialogContext).pop();
                  onSave(parsed);
                }
              },
              child: Text(localizations.save),
            ),
          ],
        );
      },
    );
  }

  Widget _buildInvestmentCard({
    required Key editButtonKey,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String primaryValue,
    String? secondaryInfo,
    required VoidCallback onEdit,
  }) {
    final defaultColorScheme = Theme.of(context).colorScheme;

    return Card(
      color: defaultColorScheme.onSecondary,
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: iconColor.withValues(alpha: 0.15),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: defaultColorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    primaryValue,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: defaultColorScheme.onSurface,
                    ),
                  ),
                  if (secondaryInfo != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      secondaryInfo,
                      style: TextStyle(
                        fontSize: 13,
                        color:
                            defaultColorScheme.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            IconButton(
              key: editButtonKey,
              icon: Icon(Icons.edit, color: defaultColorScheme.onSurface),
              tooltip: AppLocalizations.of(context)!.edit,
              onPressed: onEdit,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final defaultColorScheme = Theme.of(context).colorScheme;
    final localizations = AppLocalizations.of(context)!;

    final btcBrlTotal = _btcAmount * (_btcBrlRate ?? 0.0);
    final usdBrlTotal = _usdAmount * (_usdBrlRate ?? 0.0);
    final totalInvestments = btcBrlTotal + usdBrlTotal + _otherInvestments;

    final btcRateText = _btcBrlRate != null
        ? _brlFormat.format(_btcBrlRate)
        : (_isLoadingQuotes ? '...' : '--');
    final usdRateText = _usdBrlRate != null
        ? _brlFormat.format(_usdBrlRate)
        : (_isLoadingQuotes ? '...' : '--');

    const hiddenBrl = 'R\$ ••••••';
    final btcPrimary =
        widget.hideValues ? hiddenBrl : _brlFormat.format(btcBrlTotal);
    final btcAmountText = widget.hideValues ? '••••' : _formatBtc(_btcAmount);
    final usdPrimary =
        widget.hideValues ? hiddenBrl : _brlFormat.format(usdBrlTotal);
    final usdAmountText =
        widget.hideValues ? '••••' : '\$${_usdAmount.toStringAsFixed(2)}';
    final otherPrimary =
        widget.hideValues ? hiddenBrl : _brlFormat.format(_otherInvestments);
    final totalPrimary =
        widget.hideValues ? hiddenBrl : _brlFormat.format(totalInvestments);

    return RefreshIndicator(
      onRefresh: _fetchQuotes,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                localizations.investments,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: defaultColorScheme.onSurface,
                ),
              ),
              IconButton(
                key: const Key('refresh_quotes_button'),
                onPressed: _isLoadingQuotes ? null : _fetchQuotes,
                tooltip: localizations.refresh,
                icon: _isLoadingQuotes
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(Icons.refresh, color: defaultColorScheme.onSurface),
              ),
            ],
          ),
          if (_quoteError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                _quoteError!,
                style: TextStyle(
                  color: defaultColorScheme.error,
                  fontSize: 13,
                ),
              ),
            ),
          _buildInvestmentCard(
            editButtonKey: const Key('edit_btc'),
            icon: Icons.currency_bitcoin,
            iconColor: Colors.orange,
            title: localizations.bitcoin,
            primaryValue: btcPrimary,
            secondaryInfo:
                '${localizations.amount}: $btcAmountText BTC  •  ${localizations.rate}: $btcRateText',
            onEdit: () => _showEditDialog(
              title: localizations.bitcoin,
              initialValue: _btcAmount,
              maxDecimals: 8,
              onSave: (val) => _saveInvestments(btcAmount: val),
            ),
          ),
          _buildInvestmentCard(
            editButtonKey: const Key('edit_usd'),
            icon: Icons.attach_money,
            iconColor: Colors.green,
            title: localizations.dollar,
            primaryValue: usdPrimary,
            secondaryInfo:
                '${localizations.amount}: $usdAmountText  •  ${localizations.rate}: $usdRateText',
            onEdit: () => _showEditDialog(
              title: localizations.dollar,
              initialValue: _usdAmount,
              maxDecimals: 2,
              onSave: (val) => _saveInvestments(usdAmount: val),
            ),
          ),
          _buildInvestmentCard(
            editButtonKey: const Key('edit_other_investments'),
            icon: Icons.account_balance_wallet,
            iconColor: Colors.blue,
            title: localizations.otherInvestments,
            primaryValue: otherPrimary,
            onEdit: () => _showEditDialog(
              title: localizations.otherInvestments,
              initialValue: _otherInvestments,
              maxDecimals: 2,
              onSave: (val) => _saveInvestments(otherInvestments: val),
            ),
          ),
          const SizedBox(height: 8),
          Card(
            key: const Key('total_investments_card'),
            color: defaultColorScheme.onSurface,
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    localizations.totalInvestments,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: defaultColorScheme.surface.withValues(alpha: 0.8),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    totalPrimary,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: defaultColorScheme.surface,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
