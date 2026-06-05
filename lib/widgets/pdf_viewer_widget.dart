import 'package:flutter/material.dart';

/// Widget PDF Viewer intégré pour prévisualiser les rapports générés
/// Permet de visualiser le PDF directement dans l'application avant exportation
class PdfViewerWidget extends StatefulWidget {
  final String pdfUrl;
  final String title;
  final VoidCallback? onDownload;
  final VoidCallback? onShare;

  const PdfViewerWidget({
    required this.pdfUrl,
    this.title = 'Rapport PDF',
    this.onDownload,
    this.onShare,
    super.key,
  });

  @override
  State<PdfViewerWidget> createState() => _PdfViewerWidgetState();
}

class _PdfViewerWidgetState extends State<PdfViewerWidget> {
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  Future<void> _loadPdf() async {
    try {
      // Simuler le chargement du PDF
      await Future.delayed(const Duration(milliseconds: 1500));
      
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _error = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            onPressed: widget.onDownload,
            tooltip: 'Télécharger',
          ),
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: widget.onShare,
            tooltip: 'Partager',
          ),
        ],
      ),
      body: _isLoading
          ? _buildLoadingWidget()
          : _error != null
              ? _buildErrorWidget()
              : _buildPdfViewer(),
    );
  }

  Widget _buildLoadingWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
          ),
          const SizedBox(height: 16),
          Text(
            'Chargement du PDF...',
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.error_outline,
            size: 64,
            color: Colors.red[400],
          ),
          const SizedBox(height: 16),
          Text(
            'Erreur lors du chargement du PDF',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[800],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _error ?? 'Erreur inconnue',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _loadPdf,
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPdfViewer() {
    // Placeholder pour le viewer PDF réel
    // Dans une implémentation complète, utiliser flutter_pdfview ou syncfusion_flutter_pdfviewer
    return Container(
      color: Colors.grey[200],
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.picture_as_pdf,
              size: 100,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Aperçu du PDF',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.pdfUrl,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[500],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.symmetric(horizontal: 32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: Column(
                children: [
                  _buildPdfPreviewRow('Relevé Mensuel', Icons.description),
                  const SizedBox(height: 8),
                  _buildPdfPreviewRow('Bilan Carbone', Icons.eco),
                  const SizedBox(height: 8),
                  _buildPdfPreviewRow('Rapport ESG', Icons.assessment),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPdfPreviewRow(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.green, size: 20),
        const SizedBox(width: 12),
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            color: Colors.black87,
          ),
        ),
        const Spacer(),
        const Icon(Icons.check_circle, color: Colors.green, size: 16),
      ],
    );
  }
}

/// Widget de sélection de type de rapport PDF
class PdfReportSelector extends StatefulWidget {
  final Function(String) onReportSelected;

  const PdfReportSelector({
    required this.onReportSelected,
    super.key,
  });

  @override
  State<PdfReportSelector> createState() => _PdfReportSelectorState();
}

class _PdfReportSelectorState extends State<PdfReportSelector> {
  String _selectedReport = 'monthly';

  final Map<String, String> _reportTypes = {
    'monthly': 'Relevé Mensuel',
    'carbon': 'Bilan Carbone',
    'esg': 'Rapport ESG Complet',
  };

  final Map<String, IconData> _reportIcons = {
    'monthly': Icons.description,
    'carbon': Icons.eco,
    'esg': Icons.assessment,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Sélectionner le type de rapport',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          for (final entry in _reportTypes.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _buildReportTypeItem(entry),
            ),
        ],
      ),
    );
  }

  Widget _buildReportTypeItem(MapEntry<String, String> entry) {
    final reportKey = entry.key;
    final reportLabel = entry.value;
    final isSelected = reportKey == _selectedReport;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedReport = reportKey;
        });
        widget.onReportSelected(reportKey);
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? Colors.green : Colors.grey[300]!,
          ),
        ),
        child: Row(
          children: [
            Icon(
              _reportIcons[reportKey],
              color: isSelected ? Colors.white : Colors.green,
            ),
            const SizedBox(width: 12),
            Text(
              reportLabel,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: isSelected ? Colors.white : Colors.black87,
              ),
            ),
            const Spacer(),
            if (isSelected)
              const Icon(
                Icons.check_circle,
                color: Colors.white,
              ),
          ],
        ),
      ),
    );
  }
}
