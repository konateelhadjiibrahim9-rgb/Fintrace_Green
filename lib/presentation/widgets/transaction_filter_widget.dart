import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../data/models/transaction_model.dart';

class TransactionFilterWidget extends StatefulWidget {
  final Function(TransactionFilter) onFilterApplied;
  final Function()? onReset;
  final bool showFullScreen;
  final TransactionFilter? initialFilter;

  const TransactionFilterWidget({
    super.key,
    required this.onFilterApplied,
    this.onReset,
    this.showFullScreen = false,
    this.initialFilter,
  });

  @override
  State<TransactionFilterWidget> createState() =>
      _TransactionFilterWidgetState();
}

class TransactionFilter {
  final String? accountId;
  final DateTime? startDate;
  final DateTime? endDate;
  final String? category;
  final TransactionType? type;
  final double? minAmount;
  final double? maxAmount;
  final String? searchDescription;
  final String? sortBy; // 'date', 'amount', 'category'
  final bool sortDescending;

  TransactionFilter({
    this.accountId,
    this.startDate,
    this.endDate,
    this.category,
    this.type,
    this.minAmount,
    this.maxAmount,
    this.searchDescription,
    this.sortBy = 'date',
    this.sortDescending = true,
  });

  bool get isEmpty =>
      (accountId == null || accountId!.isEmpty) &&
      startDate == null &&
      endDate == null &&
      category == null &&
      type == null &&
      minAmount == null &&
      maxAmount == null &&
      (searchDescription == null || searchDescription!.isEmpty);

  TransactionFilter copyWith({
    String? accountId,
    DateTime? startDate,
    DateTime? endDate,
    String? category,
    TransactionType? type,
    double? minAmount,
    double? maxAmount,
    String? searchDescription,
    String? sortBy,
    bool? sortDescending,
  }) {
    return TransactionFilter(
      accountId: accountId ?? this.accountId,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      category: category ?? this.category,
      type: type ?? this.type,
      minAmount: minAmount ?? this.minAmount,
      maxAmount: maxAmount ?? this.maxAmount,
      searchDescription: searchDescription ?? this.searchDescription,
      sortBy: sortBy ?? this.sortBy,
      sortDescending: sortDescending ?? this.sortDescending,
    );
  }
}

class _TransactionFilterWidgetState extends State<TransactionFilterWidget> {
  late TransactionFilter _currentFilter;
  late TextEditingController _searchController;
  late TextEditingController _minAmountController;
  late TextEditingController _maxAmountController;

  static const List<String> _categories = [
    'Alimentation',
    'Transport',
    'Santé',
    'Éducation',
    'Divertissement',
    'Logement',
    'Autres',
  ];

  @override
  void initState() {
    super.initState();
    _currentFilter = widget.initialFilter ?? TransactionFilter();
    _searchController = TextEditingController();
    _minAmountController = TextEditingController();
    _maxAmountController = TextEditingController();

    _syncControllersFromFilter();
  }

  @override
  void didUpdateWidget(covariant TransactionFilterWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialFilter != oldWidget.initialFilter &&
        widget.initialFilter != null) {
      _currentFilter = widget.initialFilter!;
      _syncControllersFromFilter();
      setState(() {});
    }
  }

  void _syncControllersFromFilter() {
    _searchController.text = _currentFilter.searchDescription ?? '';
    _minAmountController.text = _currentFilter.minAmount?.toString() ?? '';
    _maxAmountController.text = _currentFilter.maxAmount?.toString() ?? '';
  }

  @override
  void dispose() {
    _searchController.dispose();
    _minAmountController.dispose();
    _maxAmountController.dispose();
    super.dispose();
  }

  Future<void> _selectDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange:
          _currentFilter.startDate != null && _currentFilter.endDate != null
          ? DateTimeRange(
              start: _currentFilter.startDate!,
              end: _currentFilter.endDate!,
            )
          : null,
    );

    if (picked != null) {
      setState(() {
        _currentFilter = _currentFilter.copyWith(
          startDate: picked.start,
          endDate: picked.end,
        );
      });
    }
  }

  void _resetFilters() {
    setState(() {
      _currentFilter = widget.initialFilter ?? TransactionFilter();
      _searchController.clear();
      _minAmountController.clear();
      _maxAmountController.clear();
    });
    widget.onReset?.call();
  }

  void _applyFilters() {
    _currentFilter = _currentFilter.copyWith(
      searchDescription: _searchController.text.isEmpty
          ? null
          : _searchController.text,
      minAmount: _minAmountController.text.isEmpty
          ? null
          : double.tryParse(_minAmountController.text),
      maxAmount: _maxAmountController.text.isEmpty
          ? null
          : double.tryParse(_maxAmountController.text),
    );
    widget.onFilterApplied(_currentFilter);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.showFullScreen) {
      return _buildFullScreenFilter();
    }
    return _buildCompactFilter();
  }

  Widget _buildCompactFilter() {
    return SingleChildScrollView(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Filtres'),
            const SizedBox(height: 12),
            _buildDateRangeFilter(),
            const SizedBox(height: 12),
            _buildTypeFilter(),
            const SizedBox(height: 12),
            _buildCategoryFilter(),
            const SizedBox(height: 12),
            _buildAmountRangeFilter(),
            const SizedBox(height: 12),
            _buildSearchFilter(),
            const SizedBox(height: 12),
            _buildSortFilter(),
            const SizedBox(height: 16),
            _buildActionButtons(),
          ],
        ),
      ),
    );
  }

  Widget _buildFullScreenFilter() {
    return Scaffold(
      appBar: AppBar(title: const Text('Filtres avancés'), elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle('Plage de dates'),
            const SizedBox(height: 12),
            _buildDateRangeFilter(),
            const SizedBox(height: 24),
            _buildSectionTitle('Type de transaction'),
            const SizedBox(height: 12),
            _buildTypeFilter(),
            const SizedBox(height: 24),
            _buildSectionTitle('Catégorie'),
            const SizedBox(height: 12),
            _buildCategoryFilter(),
            const SizedBox(height: 24),
            _buildSectionTitle('Plage de montants'),
            const SizedBox(height: 12),
            _buildAmountRangeFilter(),
            const SizedBox(height: 24),
            _buildSectionTitle('Recherche'),
            const SizedBox(height: 12),
            _buildSearchFilter(),
            const SizedBox(height: 24),
            _buildSectionTitle('Tri'),
            const SizedBox(height: 12),
            _buildSortFilter(),
            const SizedBox(height: 32),
            _buildActionButtons(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
    );
  }

  Widget _buildDateRangeFilter() {
    return GestureDetector(
      onTap: _selectDateRange,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey[300]!),
          borderRadius: BorderRadius.circular(8),
          color: Colors.white,
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today, color: AppColors.primaryColor),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_currentFilter.startDate != null &&
                      _currentFilter.endDate != null)
                    Text(
                      '${DateFormat('dd/MM/yyyy').format(_currentFilter.startDate!)} - ${DateFormat('dd/MM/yyyy').format(_currentFilter.endDate!)}',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    )
                  else
                    const Text(
                      'Sélectionner une plage',
                      style: TextStyle(color: Colors.grey),
                    ),
                ],
              ),
            ),
            if (_currentFilter.startDate != null)
              GestureDetector(
                onTap: () {
                  setState(() {
                    _currentFilter = _currentFilter.copyWith(
                      startDate: null,
                      endDate: null,
                    );
                  });
                },
                child: const Icon(Icons.close, color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeFilter() {
    return Wrap(
      spacing: 8,
      children: TransactionType.values.map((type) {
        final isSelected = _currentFilter.type == type;
        final label = type == TransactionType.income ? 'Revenu' : 'Dépense';
        return FilterChip(
          label: Text(label),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              _currentFilter = _currentFilter.copyWith(
                type: selected ? type : null,
              );
            });
          },
          selectedColor: AppColors.primaryColor.withValues(alpha: 0.2),
          labelStyle: TextStyle(
            color: isSelected ? AppColors.primaryColor : Colors.grey[700],
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryFilter() {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: _categories.map((category) {
        final isSelected = _currentFilter.category == category;
        return FilterChip(
          label: Text(category),
          selected: isSelected,
          onSelected: (selected) {
            setState(() {
              _currentFilter = _currentFilter.copyWith(
                category: selected ? category : null,
              );
            });
          },
          selectedColor: AppColors.secondaryColor.withValues(alpha: 0.2),
          labelStyle: TextStyle(
            color: isSelected ? AppColors.secondaryColor : Colors.grey[700],
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAmountRangeFilter() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _minAmountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Montant min',
              prefixIcon: const Icon(Icons.attach_money),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextField(
            controller: _maxAmountController,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Montant max',
              prefixIcon: const Icon(Icons.attach_money),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchFilter() {
    return TextField(
      controller: _searchController,
      decoration: InputDecoration(
        labelText: 'Rechercher par description',
        prefixIcon: const Icon(Icons.search),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear),
                onPressed: () {
                  _searchController.clear();
                  setState(() {});
                },
              )
            : null,
      ),
      onChanged: (_) {
        setState(() {});
      },
    );
  }

  Widget _buildSortFilter() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Trier par:'),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: DropdownButton<String>(
                value: _currentFilter.sortBy,
                isExpanded: true,
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _currentFilter = _currentFilter.copyWith(sortBy: value);
                    });
                  }
                },
                items: [
                  const DropdownMenuItem(value: 'date', child: Text('Date')),
                  const DropdownMenuItem(
                    value: 'amount',
                    child: Text('Montant'),
                  ),
                  const DropdownMenuItem(
                    value: 'category',
                    child: Text('Catégorie'),
                  ),
                ].toList(),
              ),
            ),
            const SizedBox(width: 12),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('↑'),
                  tooltip: 'Croissant',
                ),
                ButtonSegment(
                  value: true,
                  label: Text('↓'),
                  tooltip: 'Décroissant',
                ),
              ],
              selected: {_currentFilter.sortDescending},
              onSelectionChanged: (Set<bool> newSelection) {
                setState(() {
                  _currentFilter = _currentFilter.copyWith(
                    sortDescending: newSelection.first,
                  );
                });
              },
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildActionButtons() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: _resetFilters,
            child: const Text('Réinitialiser'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: ElevatedButton(
            onPressed: _applyFilters,
            child: const Text('Appliquer'),
          ),
        ),
      ],
    );
  }
}
