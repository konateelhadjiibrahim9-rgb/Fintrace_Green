import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fin_trace/data/models/export_model.dart';
import 'package:fin_trace/presentation/providers/export_data_provider.dart';
import 'package:fin_trace/core/constants/app_colors.dart';
import 'package:intl/intl.dart';

class ExportDataScreen extends ConsumerStatefulWidget {
  const ExportDataScreen({super.key});

  @override
  ConsumerState<ExportDataScreen> createState() => _ExportDataScreenState();
}

class _ExportDataScreenState extends ConsumerState<ExportDataScreen> {
  ExportFormat _selectedFormat = ExportFormat.pdf;
  ExportPeriod _selectedPeriod = ExportPeriod.month;
  late DateTime _startDate;
  late DateTime _endDate;

  @override
  void initState() {
    super.initState();
    _initializeDates();
  }

  void _initializeDates() {
    final now = DateTime.now();
    _endDate = now;

    switch (_selectedPeriod) {
      case ExportPeriod.week:
        _startDate = now.subtract(const Duration(days: 7));
        break;
      case ExportPeriod.month:
        _startDate = DateTime(now.year, now.month - 1, now.day);
        break;
      case ExportPeriod.quarter:
        _startDate = DateTime(now.year, now.month - 3, now.day);
        break;
      case ExportPeriod.year:
        _startDate = DateTime(now.year - 1, now.month, now.day);
        break;
      case ExportPeriod.custom:
        _startDate = DateTime(now.year, now.month, 1);
        break;
    }
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM yyyy', 'fr_FR').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final exports = ref.watch(userExportsProvider(null));
    final stats = ref.watch(exportStatisticsProvider(null));

    return Scaffold(
      appBar: AppBar(title: const Text('Exporter & Partager'), elevation: 0),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildExportForm(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _buildStatsCard(stats),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Exports Récents',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          exports.when(
            data: (items) => SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.file_download_outlined,
                            size: 64,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Aucun export',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final export = items[index];
                return _buildExportCard(export);
              }, childCount: items.isEmpty ? 1 : items.length),
            ),
            loading: () => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: const CircularProgressIndicator(),
              ),
            ),
            error: (error, _) => SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('Erreur: $error'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportForm() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Créer un nouvel export',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<ExportFormat>(
              value: _selectedFormat,
              decoration: InputDecoration(
                labelText: 'Format d\'export',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: ExportFormat.values.map((format) {
                return DropdownMenuItem(
                  value: format,
                  child: Text(format.name.toUpperCase()),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedFormat = value);
                }
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<ExportPeriod>(
              value: _selectedPeriod,
              decoration: InputDecoration(
                labelText: 'Période',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              items: ExportPeriod.values.map((period) {
                final export = ExportModel(
                  id: '',
                  userId: '',
                  format: _selectedFormat,
                  period: period,
                  startDate: DateTime.now(),
                  endDate: DateTime.now(),
                  transactionCount: 0,
                  totalAmount: 0,
                  createdAt: DateTime.now(),
                );
                return DropdownMenuItem(
                  value: period,
                  child: Text(export.getPeriodLabel()),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    _selectedPeriod = value;
                    _initializeDates();
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _startDate,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setState(() => _startDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Début',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(_formatDate(_startDate)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _endDate,
                        firstDate: _startDate,
                        lastDate: DateTime.now(),
                      );
                      if (picked != null) {
                        setState(() => _endDate = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Fin',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(_formatDate(_endDate)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.download_outlined),
                label: const Text('Créer l\'export'),
                onPressed: () {
                  _showExportOptions();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard(AsyncValue<Map<String, dynamic>> stats) {
    return stats.when(
      data: (data) => Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Statistiques',
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatItem(
                    'Total exports',
                    '${data['total'] ?? 0}',
                    Icons.file_present_outlined,
                  ),
                  _buildStatItem(
                    'Format favori',
                    _getMostUsedFormat(data['byFormat'] as Map<String, int>?),
                    Icons.favorite_outline,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      loading: () => const SizedBox(
        height: 100,
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stackTrace) => const SizedBox(),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: AppColors.primaryColor, size: 32),
        const SizedBox(height: 8),
        Text(value, style: Theme.of(context).textTheme.titleSmall),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }

  String _getMostUsedFormat(Map<String, int>? formats) {
    if (formats == null || formats.isEmpty) return 'N/A';
    final maxFormat = formats.entries
        .reduce((a, b) => a.value > b.value ? a : b)
        .key;
    return maxFormat.toUpperCase();
  }

  Widget _buildExportCard(ExportModel export) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Icon(
          _getFormatIcon(export.format),
          color: AppColors.primaryColor,
        ),
        title: Text(
          'Export ${export.getFormatLabel()}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(export.getDateRange()),
            Text(
              '${export.transactionCount} transactions • ${export.totalAmount.toStringAsFixed(2)} XOF',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
        trailing: PopupMenuButton(
          itemBuilder: (context) => [
            if (export.fileUrl != null)
              PopupMenuItem(
                child: const Text('Télécharger'),
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Téléchargement en cours...')),
                  );
                },
              ),
            PopupMenuItem(
              child: const Text('Partager'),
              onTap: () {
                _showShareOptions(export);
              },
            ),
            PopupMenuItem(
              child: const Text('Supprimer'),
              onTap: () {
                ref
                    .read(exportDataStateProvider(null).notifier)
                    .deleteExport(export.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  IconData _getFormatIcon(ExportFormat format) {
    switch (format) {
      case ExportFormat.pdf:
        return Icons.picture_as_pdf_outlined;
      case ExportFormat.csv:
        return Icons.table_chart_outlined;
      case ExportFormat.json:
        return Icons.code_outlined;
      case ExportFormat.excel:
        return Icons.table_rows_outlined;
    }
  }

  void _showExportOptions() async {
    final messenger = ScaffoldMessenger.of(context);
    final exportNotifier = ref.read(exportDataStateProvider(null).notifier);

    final export = ExportModel(
      id: '',
      userId: '',
      format: _selectedFormat,
      period: _selectedPeriod,
      startDate: _startDate,
      endDate: _endDate,
      transactionCount: 0,
      totalAmount: 0,
      createdAt: DateTime.now(),
    );

    try {
      await exportNotifier.createExport(export);
      if (!mounted) return;
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Export créé avec succès'),
          backgroundColor: Color(0xFF2E7D32),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la création de l\'export: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showShareOptions(ExportModel export) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Partager l\'export',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            ListTile(
              leading: const Icon(Icons.email_outlined),
              title: const Text('Email'),
              trailing: const Icon(Icons.navigate_next),
              onTap: () {
                Navigator.pop(context);
                _showEmailDialog(export);
              },
            ),
            ListTile(
              leading: const Icon(Icons.chat_bubble_outline),
              title: const Text('WhatsApp'),
              trailing: const Icon(Icons.navigate_next),
              onTap: () {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Partage WhatsApp en préparation'),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.share_outlined),
              title: const Text('Autre application'),
              trailing: const Icon(Icons.navigate_next),
              onTap: () {
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showEmailDialog(ExportModel export) {
    final emailController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Partager par email'),
        content: TextField(
          controller: emailController,
          decoration: InputDecoration(
            labelText: 'Adresse email',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          keyboardType: TextInputType.emailAddress,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Email envoyé à ${emailController.text}'),
                ),
              );
            },
            child: const Text('Envoyer'),
          ),
        ],
      ),
    );
  }
}
