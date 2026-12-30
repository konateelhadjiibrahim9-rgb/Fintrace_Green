import 'package:image_picker/image_picker.dart';

import '../../../domain/receipts/receipt_draft.dart';
import 'receipt_review_dialog.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/business_model.dart';
import 'package:fin_trace/data/models/business_journal_outbox_item.dart';
import 'package:fin_trace/data/models/business_obligation_model.dart';
import 'package:fin_trace/data/repositories/business_ledger_repository.dart';
import 'package:fin_trace/presentation/providers/business_ledger_provider.dart';

class BusinessLedgerScreen extends ConsumerStatefulWidget {
  final String businessId;
  final String businessName;
  final String? role;

  const BusinessLedgerScreen({
    super.key,
    required this.businessId,
    required this.businessName,
    this.role,
  });

  @override
  ConsumerState<BusinessLedgerScreen> createState() =>
      _BusinessLedgerScreenState();
}

class _BusinessLedgerScreenState extends ConsumerState<BusinessLedgerScreen> {
  late DateTimeRange _range;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _range = DateTimeRange(
      start: DateTime(now.year, now.month),
      end: DateTime(now.year, now.month, now.day, 23, 59, 59, 999),
    );
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.role;
    final canManage =
        role == null || const ['owner', 'admin', 'manager'].contains(role);
    final canPost =
        role == null ||
        const ['owner', 'admin', 'manager', 'member'].contains(role);
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.businessName, overflow: TextOverflow.ellipsis),
          actions: [
            IconButton(
              tooltip: 'Choisir la période',
              onPressed: _selectPeriod,
              icon: const Icon(Icons.date_range),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.account_balance_wallet), text: 'Caisses'),
              Tab(icon: Icon(Icons.receipt_long), text: 'Journal'),
              Tab(icon: Icon(Icons.fact_check_outlined), text: 'Synthèse'),
              Tab(
                icon: Icon(Icons.request_quote_outlined),
                text: 'Obligations',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _CashboxesTab(businessId: widget.businessId, canManage: canManage),
            _JournalTab(
              businessId: widget.businessId,
              range: _range,
              canPost: canPost,
            ),
            _ReconciliationTab(businessId: widget.businessId, range: _range),
            _ObligationsTab(businessId: widget.businessId),
          ],
        ),
      ),
    );
  }

  Future<void> _selectPeriod() async {
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
      initialDateRange: _range,
      helpText: 'Période du journal et de la synthèse',
    );
    if (selected == null || !mounted) return;
    setState(() {
      _range = DateTimeRange(
        start: DateTime(
          selected.start.year,
          selected.start.month,
          selected.start.day,
        ),
        end: DateTime(
          selected.end.year,
          selected.end.month,
          selected.end.day,
          23,
          59,
          59,
          999,
        ),
      );
    });
  }
}

class _ObligationsTab extends ConsumerStatefulWidget {
  const _ObligationsTab({required this.businessId});
  final String businessId;

  @override
  ConsumerState<_ObligationsTab> createState() => _ObligationsTabState();
}

class _ObligationsTabState extends ConsumerState<_ObligationsTab> {
  var _kind = BusinessObligationKind.payable;
  var _page = 1;

  @override
  Widget build(BuildContext context) {
    final query = (widget.businessId, _kind, _page);
    final result = ref.watch(businessObligationsProvider(query));
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Row(
            children: [
              Expanded(
                child: SegmentedButton<BusinessObligationKind>(
                  segments: BusinessObligationKind.values
                      .map(
                        (kind) => ButtonSegment(
                          value: kind,
                          label: Text(
                            kind == BusinessObligationKind.payable
                                ? 'Dettes'
                                : 'Créances',
                          ),
                        ),
                      )
                      .toList(),
                  selected: {_kind},
                  onSelectionChanged: (selection) => setState(() {
                    _kind = selection.first;
                    _page = 1;
                  }),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: result.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, _) => _LedgerError(
              error: error,
              retry: () => ref.invalidate(businessObligationsProvider(query)),
            ),
            data: (page) => RefreshIndicator(
              onRefresh: () async {
                final refreshed = ref.refresh(
                  businessObligationsProvider(query).future,
                );
                await refreshed;
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(12),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Échéancier de cette page',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'À jour ${_money(page.aging.current)} ${page.currency} · 1–30 j ${_money(page.aging.days1to30)} ${page.currency}',
                          ),
                          Text(
                            '31–60 j ${_money(page.aging.days31to60)} ${page.currency} · >60 j ${_money(page.aging.over60)} ${page.currency}',
                          ),
                          Text(
                            'Sans échéance ${_money(page.aging.undated)} ${page.currency} · Total ${_money(page.aging.total)} ${page.currency}',
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (page.documents.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text('Aucune obligation sur cette page.'),
                      ),
                    )
                  else
                    ...page.documents.map(
                      (item) => Card(
                        child: ListTile(
                          title: Text(item.counterpartyName),
                          subtitle: Text(
                            [
                              if (item.reference != null &&
                                  item.reference!.isNotEmpty)
                                item.reference!,
                              if (item.dueDate != null)
                                'Échéance ${_shortDate(item.dueDate!)}',
                            ].join(' · '),
                          ),
                          trailing: Text(
                            '${_money(item.openAmount)} ${item.currency}',
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OutlinedButton.icon(
                        onPressed: page.page > 1
                            ? () => setState(() => _page = page.page - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left),
                        label: const Text('Précédente'),
                      ),
                      Semantics(
                        liveRegion: true,
                        child: Text('Page ${page.page}'),
                      ),
                      OutlinedButton.icon(
                        onPressed: page.hasMore
                            ? () => setState(() => _page = page.page + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right),
                        label: const Text('Suivante'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CashboxesTab extends ConsumerWidget {
  final String businessId;
  final bool canManage;
  const _CashboxesTab({required this.businessId, required this.canManage});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cashboxes = ref.watch(businessCashboxesProvider(businessId));
    return cashboxes.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _LedgerError(
        error: error,
        retry: () => ref.invalidate(businessCashboxesProvider(businessId)),
      ),
      data: (items) => Column(
        children: [
          if (canManage)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _showCreateCashbox(context, ref),
                  icon: const Icon(Icons.add),
                  label: const Text('Ajouter une caisse'),
                ),
              ),
            ),
          Expanded(
            child: items.isEmpty
                ? const _EmptyLedger(
                    message: 'Aucune caisse dans cette entreprise.',
                  )
                : RefreshIndicator(
                    onRefresh: () async =>
                        ref.invalidate(businessCashboxesProvider(businessId)),
                    child: ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final box = items[index];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              child: Icon(_cashboxIcon(box.type)),
                            ),
                            title: Text(box.name),
                            subtitle: Text(
                              '${_cashboxTypeLabel(box)} · ${box.status == 'active' ? 'Active' : 'Archivée'}',
                            ),
                            isThreeLine: false,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(_money(box.currentBalance)),
                                if (canManage)
                                  PopupMenuButton<String>(
                                    onSelected: (value) async {
                                      try {
                                        await ref
                                            .read(
                                              businessLedgerRepositoryProvider,
                                            )
                                            .updateCashbox(
                                              businessId,
                                              box.id,
                                              status: value,
                                            );
                                        ref.invalidate(
                                          businessCashboxesProvider(businessId),
                                        );
                                      } catch (error) {
                                        if (context.mounted) {
                                          _showError(context, error);
                                        }
                                      }
                                    },
                                    itemBuilder: (_) => [
                                      if (box.status == 'active')
                                        const PopupMenuItem(
                                          value: 'archived',
                                          child: Text('Archiver'),
                                        )
                                      else
                                        const PopupMenuItem(
                                          value: 'active',
                                          child: Text('Réactiver'),
                                        ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreateCashbox(BuildContext context, WidgetRef ref) async {
    final name = TextEditingController();
    final opening = TextEditingController(text: '0');
    var type = BusinessCashboxType.cash;
    var provider = 'orangeMoney';
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nouvelle caisse'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  autofocus: true,
                  maxLength: 80,
                  decoration: const InputDecoration(
                    labelText: 'Nom de la caisse',
                  ),
                ),
                DropdownButtonFormField<BusinessCashboxType>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: BusinessCashboxType.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(_typeLabel(value)),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setDialogState(
                    () => type = value ?? BusinessCashboxType.cash,
                  ),
                ),
                if (type == BusinessCashboxType.mobileMoney)
                  DropdownButtonFormField<String>(
                    initialValue: provider,
                    decoration: const InputDecoration(labelText: 'Opérateur'),
                    items: const [
                      DropdownMenuItem(
                        value: 'orangeMoney',
                        child: Text('Orange Money'),
                      ),
                      DropdownMenuItem(
                        value: 'mtnMobileMoney',
                        child: Text('MTN MoMo'),
                      ),
                      DropdownMenuItem(value: 'wave', child: Text('Wave')),
                      DropdownMenuItem(
                        value: 'moovMoney',
                        child: Text('Moov Money'),
                      ),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => provider = value ?? 'orangeMoney'),
                  ),
                TextField(
                  controller: opening,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Solde initial (F CFA)',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                final value = int.tryParse(opening.text.trim());
                if (name.text.trim().length < 2 || value == null || value < 0) {
                  _showError(context, 'Nom ou solde initial invalide.');
                  return;
                }
                try {
                  await ref
                      .read(businessLedgerRepositoryProvider)
                      .createCashbox(
                        businessId,
                        name: name.text,
                        type: type,
                        provider: type == BusinessCashboxType.mobileMoney
                            ? provider
                            : null,
                        openingBalance: value,
                      );
                  ref.invalidate(businessCashboxesProvider(businessId));
                  if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                } catch (error) {
                  if (dialogContext.mounted) _showError(dialogContext, error);
                }
              },
              child: const Text('Créer'),
            ),
          ],
        ),
      ),
    );
    name.dispose();
    opening.dispose();
    if (created == true && context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Caisse créée.')));
    }
  }
}

class _JournalTab extends ConsumerStatefulWidget {
  final String businessId;
  final DateTimeRange range;
  final bool canPost;
  const _JournalTab({
    required this.businessId,
    required this.range,
    required this.canPost,
  });

  @override
  ConsumerState<_JournalTab> createState() => _JournalTabState();
}

class _JournalTabState extends ConsumerState<_JournalTab> {
  String? _cashboxId;
  String? _entryType;
  int _page = 1;
  final _category = TextEditingController();
  String _appliedCategory = '';

  @override
  void dispose() {
    _category.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant _JournalTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.range != widget.range) _page = 1;
  }

  @override
  Widget build(BuildContext context) {
    final boxesAsync = ref.watch(businessCashboxesProvider(widget.businessId));
    final syncState = ref.watch(businessJournalSyncProvider);
    final queuedItems = syncState.items
        .where(
          (item) =>
              item.businessId == widget.businessId &&
              item.status != BusinessJournalOutboxStatus.synced &&
              item.resolutionItemId == null,
        )
        .toList();
    final filter = BusinessJournalFilter(
      startDate: widget.range.start,
      endDate: widget.range.end,
      cashboxId: _cashboxId,
      category: _appliedCategory.isEmpty ? null : _appliedCategory,
      entryType: _entryType,
      page: _page,
    );
    final journal = ref.watch(
      (businessJournalProvider((widget.businessId, filter))),
    );

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: boxesAsync.when(
                      loading: () => const LinearProgressIndicator(),
                      error: (error, _) => Text(
                        BusinessLedgerRepository.readableError(error),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                      data: (boxes) => DropdownButtonFormField<String?>(
                        initialValue: _cashboxId,
                        decoration: const InputDecoration(labelText: 'Caisse'),
                        items: [
                          const DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Toutes les caisses'),
                          ),
                          ...boxes.map(
                            (box) => DropdownMenuItem<String?>(
                              value: box.id,
                              child: Text(
                                box.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ],
                        onChanged: (value) => setState(() {
                          _cashboxId = value;
                          _page = 1;
                        }),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: DropdownButtonFormField<String?>(
                      initialValue: _entryType,
                      decoration: const InputDecoration(labelText: 'Sens'),
                      items: const [
                        DropdownMenuItem(value: null, child: Text('Tout')),
                        DropdownMenuItem(
                          value: 'income',
                          child: Text('Entrées'),
                        ),
                        DropdownMenuItem(
                          value: 'expense',
                          child: Text('Sorties'),
                        ),
                        DropdownMenuItem(
                          value: 'transfer',
                          child: Text('Transferts'),
                        ),
                      ],
                      onChanged: (value) => setState(() {
                        _entryType = value;
                        _page = 1;
                      }),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _category,
                      decoration: const InputDecoration(
                        labelText: 'Catégorie',
                        hintText: 'Ex. ventes, stock',
                      ),
                      onSubmitted: (value) => setState(() {
                        _appliedCategory = value.trim();
                        _page = 1;
                      }),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Appliquer la catégorie',
                    onPressed: () => setState(() {
                      _appliedCategory = _category.text.trim();
                      _page = 1;
                    }),
                    icon: const Icon(Icons.search),
                  ),
                  if (widget.canPost)
                    IconButton(
                      tooltip: 'Préparer un reçu',
                      onPressed: () => boxesAsync.whenData(_reviewReceipt),
                      icon: const Icon(Icons.document_scanner_outlined),
                    ),
                  if (widget.canPost)
                    IconButton.filledTonal(
                      tooltip: 'Ajouter une écriture',
                      onPressed: () => boxesAsync.whenData(
                        (boxes) => _showCreateEntry(context, boxes),
                      ),
                      icon: const Icon(Icons.add),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (queuedItems.isNotEmpty || syncState.error != null)
          _BusinessJournalOutboxCard(items: queuedItems, state: syncState),
        journal.when(
          loading: () =>
              const Expanded(child: Center(child: CircularProgressIndicator())),
          error: (error, _) => Expanded(
            child: _LedgerError(
              error: error,
              retry: () => ref.invalidate(
                businessJournalProvider((widget.businessId, filter)),
              ),
            ),
          ),
          data: (page) => Expanded(
            child: Column(
              children: [
                _TotalsHeader(totals: page.totals),
                Expanded(
                  child: page.entries.isEmpty
                      ? const _EmptyLedger(
                          message: 'Aucune écriture sur cette période.',
                        )
                      : RefreshIndicator(
                          onRefresh: () async => ref.invalidate(
                            businessJournalProvider((
                              widget.businessId,
                              filter,
                            )),
                          ),
                          child: ListView.builder(
                            itemCount: page.entries.length,
                            itemBuilder: (context, index) => _EntryTile(
                              entry: page.entries[index],
                              boxes: boxesAsync.valueOrNull ?? const [],
                            ),
                          ),
                        ),
                ),
                if (page.totalPages > 1)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: 'Page précédente',
                          onPressed: _page > 1
                              ? () => setState(() => _page--)
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        Text('Page ${page.page} sur ${page.totalPages}'),
                        IconButton(
                          tooltip: 'Page suivante',
                          onPressed: _page < page.totalPages
                              ? () => setState(() => _page++)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _reviewReceipt(List<BusinessCashboxModel> boxes) async {
    final active = boxes.where((box) => box.status == 'active').toList();
    if (active.isEmpty) {
      _showError(context, 'Créez une caisse active avant de préparer un reçu.');
      return;
    }
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Prendre une photo'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choisir une image'),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
      );
      if (image == null || !mounted) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      final draft = await showDialog<ReceiptDraft>(
        context: context,
        builder: (_) =>
            ReceiptReviewDialog(image: bytes, cashboxId: active.first.id),
      );
      if (draft != null && mounted) {
        await _showCreateEntry(context, boxes, draft: draft);
      }
    } catch (_) {
      if (mounted) _showError(context, 'Impossible de lire cette image.');
    }
  }

  Future<void> _showCreateEntry(
    BuildContext context,
    List<BusinessCashboxModel> boxes, {
    ReceiptDraft? draft,
  }) async {
    final active = boxes.where((box) => box.status == 'active').toList();
    if (active.isEmpty) {
      _showError(
        context,
        'Créez une caisse active avant d’ajouter une écriture.',
      );
      return;
    }
    final amount = TextEditingController(text: draft?.amountXof.toString());
    final category = TextEditingController(text: draft?.category);
    final description = TextEditingController(text: draft?.merchant);
    var type = draft == null ? 'income' : 'expense';
    String? sourceId = draft?.cashboxId ?? active.first.id;
    String? targetId = active.length > 1 ? active[1].id : null;
    var date = draft?.date ?? DateTime.now();
    BusinessJournalOutboxItem? queuedItem;
    final created = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Nouvelle écriture'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: draft == null
                      ? const [
                          DropdownMenuItem(
                            value: 'income',
                            child: Text('Entrée'),
                          ),
                          DropdownMenuItem(
                            value: 'expense',
                            child: Text('Sortie'),
                          ),
                          DropdownMenuItem(
                            value: 'transfer',
                            child: Text('Transfert interne'),
                          ),
                        ]
                      : const [
                          DropdownMenuItem(
                            value: 'expense',
                            child: Text('Sortie'),
                          ),
                        ],
                  onChanged: (value) =>
                      setDialogState(() => type = value ?? 'income'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: sourceId,
                  decoration: const InputDecoration(labelText: 'Caisse source'),
                  items: active
                      .map(
                        (box) => DropdownMenuItem(
                          value: box.id,
                          child: Text(box.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) => setDialogState(() => sourceId = value),
                ),
                if (type == 'transfer')
                  DropdownButtonFormField<String?>(
                    initialValue: targetId,
                    decoration: const InputDecoration(
                      labelText: 'Caisse destinataire',
                    ),
                    items: active
                        .where((box) => box.id != sourceId)
                        .map(
                          (box) => DropdownMenuItem<String?>(
                            value: box.id,
                            child: Text(box.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setDialogState(() => targetId = value),
                  ),
                TextField(
                  controller: amount,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Montant entier (F CFA)',
                  ),
                ),
                if (type != 'transfer')
                  TextField(
                    controller: category,
                    decoration: const InputDecoration(labelText: 'Catégorie'),
                  ),
                TextField(
                  controller: description,
                  maxLength: 300,
                  decoration: const InputDecoration(
                    labelText: 'Description (facultative)',
                  ),
                ),
                TextButton.icon(
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: context,
                      initialDate: date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                    );
                    if (selected != null) setDialogState(() => date = selected);
                  },
                  icon: const Icon(Icons.event),
                  label: Text(
                    'Date : ${MaterialLocalizations.of(context).formatMediumDate(date)}',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Annuler'),
            ),
            FilledButton(
              onPressed: () async {
                final parsedAmount = ReceiptDraft.parseAmount(amount.text);
                if (parsedAmount == null ||
                    parsedAmount <= 0 ||
                    sourceId == null ||
                    (type == 'transfer' &&
                        (targetId == null || targetId == sourceId)) ||
                    (type != 'transfer' && category.text.trim().length < 2)) {
                  _showError(
                    dialogContext,
                    'Vérifiez le type, les caisses, le montant et la catégorie.',
                  );
                  return;
                }
                try {
                  queuedItem = await ref
                      .read(businessJournalSyncProvider.notifier)
                      .enqueue(
                        businessId: widget.businessId,
                        entryType: type,
                        cashboxId: sourceId!,
                        targetCashboxId: type == 'transfer' ? targetId : null,
                        amount: parsedAmount,
                        category: type == 'transfer' ? null : category.text,
                        description: description.text,
                        date: date,
                      );
                  ref.invalidate(businessCashboxesProvider(widget.businessId));
                  ref.invalidate(businessJournalProvider);
                  ref.invalidate(businessCashboxSummaryProvider);
                  if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                } catch (error) {
                  if (dialogContext.mounted) _showError(dialogContext, error);
                }
              },
              child: const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
    amount.dispose();
    category.dispose();
    description.dispose();
    if (created == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            queuedItem?.status == BusinessJournalOutboxStatus.synced
                ? 'Écriture synchronisée avec le serveur.'
                : 'Écriture enregistrée sur cet appareil. Synchronisation en attente.',
          ),
        ),
      );
    }
  }
}

class _BusinessJournalOutboxCard extends ConsumerWidget {
  final List<BusinessJournalOutboxItem> items;
  final BusinessJournalSyncState state;

  const _BusinessJournalOutboxCard({required this.items, required this.state});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(state.isOnline ? Icons.sync : Icons.cloud_off),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    state.isSyncing
                        ? 'Synchronisation du journal…'
                        : state.isOnline
                        ? 'Écritures en attente de synchronisation'
                        : 'Hors ligne — écritures conservées sur cet appareil',
                  ),
                ),
                if (state.isOnline && !state.isSyncing && items.isNotEmpty)
                  TextButton(
                    onPressed: () => ref
                        .read(businessJournalSyncProvider.notifier)
                        .synchronize(),
                    child: const Text('Synchroniser'),
                  ),
              ],
            ),
            if (state.error != null)
              Text(
                state.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ...items
                .take(3)
                .map(
                  (item) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${item.entryType == 'income'
                          ? 'Entrée'
                          : item.entryType == 'expense'
                          ? 'Sortie'
                          : 'Transfert'} · ${item.amount} F CFA',
                    ),
                    subtitle: Text(_statusText(item)),
                    trailing: item.status == BusinessJournalOutboxStatus.failed
                        ? IconButton(
                            tooltip: 'Réessayer',
                            onPressed: () => ref
                                .read(businessJournalSyncProvider.notifier)
                                .retry(item.id),
                            icon: const Icon(Icons.refresh),
                          )
                        : item.status == BusinessJournalOutboxStatus.conflict &&
                              item.resolutionItemId == null
                        ? IconButton(
                            tooltip: 'Corriger le conflit',
                            onPressed: () => _resolve(context, ref, item),
                            icon: const Icon(Icons.edit),
                          )
                        : null,
                  ),
                ),
            if (items.length > 3)
              Text('Et ${items.length - 3} autre(s) écriture(s) en attente.'),
          ],
        ),
      ),
    );
  }

  String _statusText(BusinessJournalOutboxItem item) {
    return switch (item.status) {
      BusinessJournalOutboxStatus.pending =>
        'En attente · essais ${item.attempts}',
      BusinessJournalOutboxStatus.syncing =>
        'Envoi en cours · essais ${item.attempts}',
      BusinessJournalOutboxStatus.failed =>
        'Échec · ${item.lastError ?? 'réessai possible'}',
      BusinessJournalOutboxStatus.conflict =>
        'Conflit · ${item.lastError ?? 'correction requise'}',
      BusinessJournalOutboxStatus.synced => 'Synchronisée',
    };
  }

  Future<void> _resolve(
    BuildContext context,
    WidgetRef ref,
    BusinessJournalOutboxItem item,
  ) async {
    final amountController = TextEditingController(
      text: item.amount.toString(),
    );
    final descriptionController = TextEditingController(
      text: item.description ?? '',
    );
    final accepted = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Corriger l’écriture en conflit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'L’écriture originale reste conservée. Une correction sera envoyée avec une nouvelle clé d’idempotence.',
            ),
            TextField(
              controller: amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Montant (F CFA)'),
            ),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Mettre en file'),
          ),
        ],
      ),
    );
    final amount = int.tryParse(amountController.text.trim());
    final description = descriptionController.text;
    amountController.dispose();
    descriptionController.dispose();
    if (accepted != true || amount == null || amount <= 0 || !context.mounted) {
      return;
    }
    await ref
        .read(businessJournalSyncProvider.notifier)
        .resolveConflict(item.id, amount: amount, description: description);
  }
}

class _ReconciliationTab extends ConsumerWidget {
  final String businessId;
  final DateTimeRange range;
  const _ReconciliationTab({required this.businessId, required this.range});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final boxesAsync = ref.watch(businessCashboxesProvider(businessId));
    return boxesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => _LedgerError(
        error: error,
        retry: () => ref.invalidate(businessCashboxesProvider(businessId)),
      ),
      data: (boxes) => boxes.isEmpty
          ? const _EmptyLedger(message: 'Aucune caisse à rapprocher.')
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: boxes.length,
              itemBuilder: (context, index) {
                final box = boxes[index];
                final summary = ref.watch(
                  businessCashboxSummaryProvider((
                    businessId,
                    box.id,
                    range.start,
                    range.end,
                  )),
                );
                return summary.when(
                  loading: () => const Card(
                    child: ListTile(
                      title: Text('Calcul du rapprochement…'),
                      trailing: CircularProgressIndicator(),
                    ),
                  ),
                  error: (error, _) => Card(
                    child: ListTile(
                      title: Text(box.name),
                      subtitle: Text(
                        BusinessLedgerRepository.readableError(error),
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                  data: (value) => Card(
                    child: ListTile(
                      leading: Icon(
                        value.balanced ? Icons.check_circle : Icons.warning,
                        color: value.balanced ? Colors.green : Colors.orange,
                      ),
                      title: Text(box.name),
                      subtitle: Text(
                        'Entrées ${_money(value.period.grossIncome)} · Sorties ${_money(value.period.grossExpense)}\n'
                        'Transferts reçus ${_money(value.period.transfersIn)} · émis ${_money(value.period.transfersOut)}',
                      ),
                      isThreeLine: true,
                      trailing: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(_money(value.recordedCurrentBalance)),
                          Text(
                            value.balanced
                                ? 'Rapproché'
                                : 'Écart ${_money(value.difference)}',
                            style: TextStyle(
                              color: value.balanced ? Colors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class _TotalsHeader extends StatelessWidget {
  final BusinessJournalTotals totals;
  const _TotalsHeader({required this.totals});

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(12, 4, 12, 8),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 18,
        runSpacing: 8,
        children: [
          Text(
            'Entrées ${_money(totals.grossIncome)}',
            style: const TextStyle(color: Colors.green),
          ),
          Text(
            'Sorties ${_money(totals.grossExpense)}',
            style: const TextStyle(color: Colors.red),
          ),
          Text('Transferts internes : ${totals.transferCount}'),
        ],
      ),
    ),
  );
}

class _EntryTile extends StatelessWidget {
  final BusinessJournalEntryModel entry;
  final List<BusinessCashboxModel> boxes;
  const _EntryTile({required this.entry, required this.boxes});

  @override
  Widget build(BuildContext context) {
    final source = _boxName(boxes, entry.cashboxId);
    final target = entry.targetCashboxId == null
        ? null
        : _boxName(boxes, entry.targetCashboxId!);
    final isTransfer = entry.entryType == 'transfer';
    final color = entry.entryType == 'income'
        ? Colors.green
        : entry.entryType == 'expense'
        ? Colors.red
        : Colors.blue;
    final label = isTransfer
        ? 'Transfert interne'
        : entry.entryType == 'income'
        ? 'Entrée'
        : 'Sortie';
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.12),
        child: Icon(
          isTransfer
              ? Icons.swap_horiz
              : entry.entryType == 'income'
              ? Icons.south_west
              : Icons.north_east,
          color: color,
        ),
      ),
      title: Text(
        entry.description.isEmpty ? entry.category : entry.description,
      ),
      subtitle: Text(
        '$label · ${entry.category} · ${_shortDate(entry.date)}\n'
        '$source${target == null ? '' : ' → $target'}',
      ),
      isThreeLine: true,
      trailing: Text(
        '${entry.entryType == 'income'
            ? '+'
            : entry.entryType == 'expense'
            ? '−'
            : ''}${_money(entry.amount)}',
        style: TextStyle(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class _LedgerError extends StatelessWidget {
  final Object error;
  final VoidCallback retry;
  const _LedgerError({required this.error, required this.retry});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline,
            color: Theme.of(context).colorScheme.error,
            size: 36,
          ),
          const SizedBox(height: 8),
          Text(
            BusinessLedgerRepository.readableError(error),
            textAlign: TextAlign.center,
          ),
          TextButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    ),
  );
}

class _EmptyLedger extends StatelessWidget {
  final String message;
  const _EmptyLedger({required this.message});
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.inbox_outlined, size: 42),
          const SizedBox(height: 8),
          Text(message),
        ],
      ),
    ),
  );
}

String _money(int amount) =>
    '${amount.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ' ')} F CFA';
String _shortDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
String _boxName(List<BusinessCashboxModel> boxes, String id) =>
    boxes.where((box) => box.id == id).map((box) => box.name).firstOrNull ?? id;
String _typeLabel(BusinessCashboxType type) => switch (type) {
  BusinessCashboxType.cash => 'Espèces',
  BusinessCashboxType.bank => 'Banque',
  BusinessCashboxType.mobileMoney => 'Mobile Money',
};
String _cashboxTypeLabel(BusinessCashboxModel box) {
  if (box.type != BusinessCashboxType.mobileMoney) return _typeLabel(box.type);
  return switch (box.provider) {
    'orangeMoney' => 'Orange Money',
    'mtnMobileMoney' => 'MTN MoMo',
    'wave' => 'Wave',
    'moovMoney' => 'Moov Money',
    _ => 'Mobile Money',
  };
}

IconData _cashboxIcon(BusinessCashboxType type) => switch (type) {
  BusinessCashboxType.cash => Icons.payments_outlined,
  BusinessCashboxType.bank => Icons.account_balance_outlined,
  BusinessCashboxType.mobileMoney => Icons.phone_android,
};

void _showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(BusinessLedgerRepository.readableError(error))),
  );
}
