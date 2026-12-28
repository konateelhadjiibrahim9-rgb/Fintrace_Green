import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../domain/receipts/receipt_draft.dart';

/// Saisie locale des informations d’un reçu avant ouverture du journal.
class ReceiptReviewDialog extends StatefulWidget {
  const ReceiptReviewDialog({
    super.key,
    required this.image,
    required this.cashboxId,
  });

  final Uint8List image;
  final String cashboxId;

  @override
  State<ReceiptReviewDialog> createState() => _ReceiptReviewDialogState();
}

class _ReceiptReviewDialogState extends State<ReceiptReviewDialog> {
  final _form = GlobalKey<FormState>();
  final _merchant = TextEditingController();
  final _amount = TextEditingController();
  final _category = TextEditingController();
  var _date = DateTime.now();

  @override
  void dispose() {
    _merchant.dispose();
    _amount.dispose();
    _category.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (selected != null && mounted) setState(() => _date = selected);
  }

  void _continue() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      ReceiptDraft(
        merchant: _merchant.text,
        date: _date,
        category: _category.text,
        cashboxId: widget.cashboxId,
        amountXof: ReceiptDraft.parseAmount(_amount.text)!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Vérifier le reçu'),
    content: Form(
      key: _form,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Semantics(
              image: true,
              label: 'Aperçu du reçu sélectionné',
              child: ExcludeSemantics(
                child: Image.memory(
                  widget.image,
                  height: 160,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) =>
                      const Text('Aperçu indisponible'),
                ),
              ),
            ),
            const Text('Saisissez les informations du reçu.'),
            TextFormField(
              controller: _merchant,
              decoration: const InputDecoration(labelText: 'Commerçant'),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Commerçant requis' : null,
            ),
            TextFormField(
              controller: _amount,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Montant XOF'),
              validator: (v) => ReceiptDraft.parseAmount(v ?? '') == null
                  ? 'Montant entier positif requis'
                  : null,
            ),
            TextFormField(
              controller: _category,
              decoration: const InputDecoration(labelText: 'Catégorie'),
              validator: (v) =>
                  v == null || v.trim().length < 2 ? 'Catégorie requise' : null,
            ),
            TextButton(
              onPressed: _pickDate,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                MaterialLocalizations.of(context).formatMediumDate(_date),
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Annuler'),
      ),
      FilledButton(
        onPressed: _continue,
        child: const Text('Préparer l’écriture'),
      ),
    ],
  );
}
