import 'package:flutter/material.dart';
import '../../../domain/receipts/receipt_draft.dart';

/// Démonstration locale du parcours WO-04 avec un reçu entièrement fictif.
class ReceiptFlowPrototype extends StatefulWidget {
  const ReceiptFlowPrototype({super.key});

  @override
  State<ReceiptFlowPrototype> createState() => _ReceiptFlowPrototypeState();
}

enum _Step { source, edit, review, done }

enum _Source { camera, gallery }

class _ReceiptFlowPrototypeState extends State<ReceiptFlowPrototype> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController(text: '12500');
  final _merchant = TextEditingController(text: 'Boutique fictive');
  _Step _step = _Step.source;
  _Source _source = _Source.camera;
  DateTime _date = DateTime(2025, 6, 12);
  String? _category = 'Fournitures';
  String? _cashbox;

  static const _categories = ['Fournitures', 'Transport', 'Services'];
  static const _cashboxes = ['Caisse principale', 'Caisse boutique'];

  @override
  void dispose() {
    _amount.dispose();
    _merchant.dispose();
    super.dispose();
  }

  void _choose(_Source source) {
    setState(() {
      _source = source;
      _amount.text = '12500';
      _merchant.text = 'Boutique fictive';
      _date = DateTime(2025, 6, 12);
      _category = 'Fournitures';
      _cashbox = null;
      _step = _Step.edit;
    });
  }

  Future<void> _chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      helpText: 'Date du reçu',
    );
    if (selected != null && mounted) setState(() => _date = selected);
  }

  Future<void> _discard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Abandonner le brouillon ?'),
        content: const Text('Les modifications locales seront perdues.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continuer'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Abandonner'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) setState(() => _step = _Step.source);
  }

  String _dateLabel(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  String? _validateAmount(String? value) {
    final text = value?.trim() ?? '';
    final parsed = ReceiptDraft.parseAmount(text);
    if (!RegExp(r'^\d+$').hasMatch(text) ||
        parsed == null ||
        parsed <= 0 ||
        parsed > 9007199254740991) {
      return 'Saisissez un montant entier positif en XOF.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Reçu fictif')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: switch (_step) {
                _Step.source => _sourceView(),
                _Step.edit => _editView(),
                _Step.review => _reviewView(),
                _Step.done => _doneView(),
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _sourceView() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Choisir une source', style: TextStyle(fontSize: 22)),
      const SizedBox(height: 8),
      const Text('Les deux actions utilisent un reçu de démonstration.'),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: () => _choose(_Source.camera),
        icon: const Icon(Icons.camera_alt_outlined),
        label: const Text('Simuler une capture'),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => _choose(_Source.gallery),
        icon: const Icon(Icons.photo_library_outlined),
        label: const Text('Simuler un import'),
      ),
    ],
  );

  Widget _receiptPreview() => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _source == _Source.camera
                ? 'Aperçu de la capture fictive'
                : 'Aperçu de l’import fictif',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const Divider(),
          const Text('Boutique fictive'),
          const Text('12/06/2025'),
          const Text('Fournitures : 12 500 XOF'),
          const Text('Document de démonstration'),
        ],
      ),
    ),
  );

  Widget _editView() => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _receiptPreview(),
        const SizedBox(height: 12),
        const Text('Vérifiez et corrigez les valeurs proposées.'),
        const SizedBox(height: 12),
        TextFormField(
          controller: _merchant,
          decoration: const InputDecoration(labelText: 'Commerçant'),
          validator: (value) =>
              value == null || value.trim().isEmpty ? 'Champ requis.' : null,
        ),
        TextFormField(
          controller: _amount,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Montant en XOF'),
          validator: _validateAmount,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _chooseDate,
          icon: const Icon(Icons.event_outlined),
          label: Text('Date du reçu : ${_dateLabel(_date)}'),
        ),
        DropdownButtonFormField<String>(
          initialValue: _category,
          decoration: const InputDecoration(labelText: 'Catégorie'),
          items: [
            for (final value in _categories)
              DropdownMenuItem(value: value, child: Text(value)),
          ],
          onChanged: (value) => setState(() => _category = value),
          validator: (value) =>
              value == null ? 'Choisissez une catégorie.' : null,
        ),
        DropdownButtonFormField<String>(
          initialValue: _cashbox,
          decoration: const InputDecoration(labelText: 'Caisse fictive'),
          items: [
            for (final value in _cashboxes)
              DropdownMenuItem(value: value, child: Text(value)),
          ],
          onChanged: (value) => setState(() => _cashbox = value),
          validator: (value) => value == null ? 'Choisissez une caisse.' : null,
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              setState(() => _step = _Step.review);
            }
          },
          child: const Text('Vérifier la dépense'),
        ),
        TextButton(onPressed: _discard, child: const Text('Abandonner')),
      ],
    ),
  );

  Widget _reviewView() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const Text('Récapitulatif', style: TextStyle(fontSize: 22)),
      const SizedBox(height: 12),
      Text('Commerçant : ${_merchant.text.trim()}'),
      Text('Date : ${_dateLabel(_date)}'),
      Text('Montant : ${_amount.text.trim()} XOF'),
      Text('Catégorie : $_category'),
      Text('Caisse : $_cashbox'),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () => setState(() => _step = _Step.done),
        child: const Text('Confirmer la simulation'),
      ),
      TextButton(
        onPressed: () => setState(() => _step = _Step.edit),
        child: const Text('Modifier'),
      ),
    ],
  );

  Widget _doneView() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        liveRegion: true,
        child: const Text('Simulation confirmée. Aucune écriture créée.'),
      ),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () => setState(() => _step = _Step.source),
        child: const Text('Recommencer'),
      ),
    ],
  );
}
