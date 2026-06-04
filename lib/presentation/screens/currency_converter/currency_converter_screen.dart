import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../data/models/supported_currency.dart';
import '../../providers/currency_provider.dart';
import '../../../core/constants/app_colors.dart';

class CurrencyConverterScreen extends ConsumerStatefulWidget {
  const CurrencyConverterScreen({super.key});

  @override
  ConsumerState<CurrencyConverterScreen> createState() =>
      _CurrencyConverterScreenState();
}

class _CurrencyConverterScreenState
    extends ConsumerState<CurrencyConverterScreen> {
  late TextEditingController _amountController;
  late SupportedCurrency _fromCurrency;
  late SupportedCurrency _toCurrency;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController();
    _fromCurrency = SupportedCurrency.xof;
    _toCurrency = SupportedCurrency.usd;
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Convertisseur de Devises'),
        elevation: 0,
        backgroundColor: AppColors.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildConverterCard(),
            const SizedBox(height: 24),
            _buildRatesCard(),
            const SizedBox(height: 24),
            _buildSettingsCard(),
          ],
        ),
      ),
    );
  }

  Widget _buildConverterCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text('Convertir', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            // Champ montant
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Montant',
                prefixIcon: const Icon(Icons.attach_money),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) {
                setState(() {});
              },
            ),
            const SizedBox(height: 16),
            // Sélection devise source
            DropdownButton<SupportedCurrency>(
              value: _fromCurrency,
              items: SupportedCurrency.values
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text('${c.code} - ${c.symbol}'),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _fromCurrency = value);
                }
              },
              isExpanded: true,
            ),
            const SizedBox(height: 12),
            // Bouton swap
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  final temp = _fromCurrency;
                  _fromCurrency = _toCurrency;
                  _toCurrency = temp;
                });
              },
              icon: const Icon(Icons.swap_vert),
              label: const Text('Inverser'),
            ),
            const SizedBox(height: 12),
            // Sélection devise cible
            DropdownButton<SupportedCurrency>(
              value: _toCurrency,
              items: SupportedCurrency.values
                  .map(
                    (c) => DropdownMenuItem(
                      value: c,
                      child: Text('${c.code} - ${c.symbol}'),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _toCurrency = value);
                }
              },
              isExpanded: true,
            ),
            const SizedBox(height: 20),
            // Résultat de conversion
            if (_amountController.text.isNotEmpty) _buildConversionResult(),
          ],
        ),
      ),
    );
  }

  Widget _buildConversionResult() {
    final amount = double.tryParse(_amountController.text) ?? 0;
    final rateAsync = ref.watch(
      exchangeRateProvider((_fromCurrency.code, _toCurrency.code)),
    );

    return rateAsync.when(
      data: (rate) {
        if (rate == null) {
          return const Text('Erreur: Impossible d\'obtenir le taux');
        }
        final converted = rate.convert(amount);
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Column(
            children: [
              Text(
                '${_fromCurrency.symbol}${amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text('='),
              const SizedBox(height: 8),
              Text(
                '${_toCurrency.symbol}${converted.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Taux: 1 ${_fromCurrency.code} = ${rate.rate.toStringAsFixed(4)} ${_toCurrency.code}',
              ),
            ],
          ),
        );
      },
      loading: () => const CircularProgressIndicator(),
      error: (error, st) => Text('Erreur: $error'),
    );
  }

  Widget _buildRatesCard() {
    final ratesAsync = ref.watch(allExchangeRatesProvider(_fromCurrency.code));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Taux actuels (Base: ${_fromCurrency.code})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            ratesAsync.when(
              data: (rates) {
                if (rates.isEmpty) {
                  return const Text('Aucun taux disponible');
                }
                return Column(
                  children: SupportedCurrency.values
                      .where((c) => rates.containsKey(c.code))
                      .take(5)
                      .map((currency) {
                        final rate = rates[currency.code] ?? 1.0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${_fromCurrency.code} → ${currency.code}'),
                              Text(rate.toStringAsFixed(4)),
                            ],
                          ),
                        );
                      })
                      .toList(),
                );
              },
              loading: () => const CircularProgressIndicator(),
              error: (error, st) => Text('Erreur: $error'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Paramètres', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 16),
            ListTile(
              title: const Text('Devise par défaut'),
              trailing: DropdownButton<SupportedCurrency>(
                value: _fromCurrency,
                items: SupportedCurrency.values
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.code)))
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    ref
                        .read(currencyPreferencesProvider.notifier)
                        .setDefaultCurrency(value);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
