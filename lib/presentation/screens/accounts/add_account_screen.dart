import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/account_model.dart';
import 'package:fin_trace/presentation/providers/account_provider.dart';
import 'package:fin_trace/presentation/providers/firebase_auth_provider.dart';

class AddAccountScreen extends ConsumerStatefulWidget {
  const AddAccountScreen({super.key});

  @override
  ConsumerState<AddAccountScreen> createState() => _AddAccountScreenState();
}

class _AddAccountScreenState extends ConsumerState<AddAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _balanceController = TextEditingController();
  String _selectedType = 'checking';
  String _currency = 'XOF';

  @override
  void dispose() {
    _nameController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _saveAccount() async {
    if (!_formKey.currentState!.validate()) return;

    final authState = ref.read(firebaseAuthProvider);
    final userId = authState.valueOrNull?.uid;

    if (userId == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Utilisateur non connecté')));
      return;
    }

    final account = AccountModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      userId: userId,
      name: _nameController.text,
      type: _selectedType,
      initialBalance: double.tryParse(_balanceController.text) ?? 0.0,
      currentBalance: double.tryParse(_balanceController.text) ?? 0.0,
      currency: _currency,
      color: '#2196F3',
      icon: 'account_balance',
      isDefault: false,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );

    final notifier = ref.read(accountNotifierProvider.notifier);
    await notifier.createAccount(account);

    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouveau compte'),
        actions: [
          TextButton(onPressed: _saveAccount, child: const Text('Enregistrer')),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nom du compte',
                  hintText: 'Ex: Compte courant',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez entrer un nom';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _balanceController,
                decoration: const InputDecoration(
                  labelText: 'Solde initial',
                  hintText: '0.00',
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Veuillez entrer un solde';
                  }
                  if (double.tryParse(value) == null) {
                    return 'Veuillez entrer un nombre valide';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _selectedType,
                decoration: const InputDecoration(labelText: 'Type de compte'),
                items: const [
                  DropdownMenuItem(
                    value: 'checking',
                    child: Text('Compte courant'),
                  ),
                  DropdownMenuItem(
                    value: 'savings',
                    child: Text('Compte épargne'),
                  ),
                  DropdownMenuItem(
                    value: 'investment',
                    child: Text('Investissement'),
                  ),
                  DropdownMenuItem(value: 'cash', child: Text('Espèces')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedType = value);
                  }
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: _currency,
                decoration: const InputDecoration(labelText: 'Devise'),
                items: const [
                  DropdownMenuItem(value: 'XOF', child: Text('FCFA (XOF)')),
                  DropdownMenuItem(value: 'EUR', child: Text('Euro (EUR)')),
                  DropdownMenuItem(value: 'USD', child: Text('Dollar (USD)')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _currency = value);
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
