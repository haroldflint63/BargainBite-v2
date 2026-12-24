import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config/app_config.dart';
import '../services/ocr_service.dart';
import '../services/receipt_insight_service.dart';

/// Receipt scanner with AI-powered categorisation.
///
/// Uses OCR.space for text extraction and Cohere for line-item categorisation
/// + spending insights. Both gracefully fall back when offline.
class ReceiptScanPage extends StatefulWidget {
  const ReceiptScanPage({
    super.key,
    OcrService? ocrService,
    ReceiptInsightService? insightService,
  })  : _injectedOcr = ocrService,
        _injectedInsights = insightService;

  final OcrService? _injectedOcr;
  final ReceiptInsightService? _injectedInsights;

  @override
  State<ReceiptScanPage> createState() => _ReceiptScanPageState();
}

// CSUN identity palette — Matador red & black are the official primaries.
const _csunRed = Color(0xFFCE1126); // CSUN Matador Red
const _csunRedDark = Color(0xFF8B0A1A);
const _csunBlack = Color(0xFF1B1B1B);
const _csunGold = Color(0xFFFFB81C); // accent (Matador gold)
const _brandRed = _csunRed;
const _brandGreen = Color(0xFF2E8B57);
const _ink = Color(0xFF1A1A1F);
const _muted = Color(0xFF6B7280);
const _surface = Color(0xFFF6F4F0);

class _ReceiptScanPageState extends State<ReceiptScanPage> {
  late final OcrService _ocr = widget._injectedOcr ?? OcrService();
  late final ReceiptInsightService _insights =
      widget._injectedInsights ?? ReceiptInsightService();
  final ImagePicker _picker = ImagePicker();

  Uint8List? _imageBytes;
  bool _isScanning = false;
  ReceiptScanResult? _receipt;
  ReceiptInsights? _insightsResult;
  String? _error;

  Future<void> _pickImage(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _receipt = null;
        _insightsResult = null;
        _error = null;
      });
      await _runScan(bytes);
    } catch (e) {
      setState(() => _error = 'Could not load image: $e');
    }
  }

  Future<void> _runScan(Uint8List bytes) async {
    setState(() {
      _isScanning = true;
      _error = null;
    });
    try {
      final receipt = await _ocr.scanReceipt(bytes);
      if (!mounted) return;
      setState(() => _receipt = receipt);
      final insights = await _insights.analyse(receipt);
      if (!mounted) return;
      setState(() => _insightsResult = insights);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Scan failed: $e');
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  void _reset() {
    setState(() {
      _imageBytes = null;
      _receipt = null;
      _insightsResult = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _surface,
      body: CustomScrollView(
        slivers: [
          _buildHeader(),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildPickerCard(),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  _buildErrorCard(_error!),
                ],
                if (_imageBytes != null) ...[
                  const SizedBox(height: 16),
                  _buildPreviewCard(),
                ],
                if (_isScanning && _receipt == null) ...[
                  const SizedBox(height: 16),
                  _buildSkeleton(),
                ],
                if (_receipt != null) ...[
                  const SizedBox(height: 16),
                  _buildSummaryStrip(),
                ],
                if (_insightsResult != null) ...[
                  const SizedBox(height: 16),
                  _buildInsightsCard(_insightsResult!),
                  const SizedBox(height: 16),
                  _buildCategoryChart(_insightsResult!),
                  const SizedBox(height: 16),
                  _buildItemsList(_insightsResult!),
                ],
                if (_receipt != null && _receipt!.rawText.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  _buildRawTextCard(_receipt!.rawText),
                ],
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final hasProductionOcr = _ocr.hasProductionKey;
    final hasLlm = AppConfig.hasAiProxy;
    return SliverAppBar(
      pinned: true,
      expandedHeight: 220,
      backgroundColor: _csunRed,
      foregroundColor: Colors.white,
      elevation: 0,
      flexibleSpace: FlexibleSpaceBar(
        titlePadding: const EdgeInsetsDirectional.only(start: 56, bottom: 16),
        title: const Text(
          'Matador Receipt Scanner',
          style: TextStyle(
              color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
        ),
        background: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                _csunRed,
                _csunRedDark,
                _csunBlack,
              ],
            ),
          ),
          child: Stack(
            children: [
              // Subtle Matador-gold corner accent
              Positioned(
                top: -40,
                right: -40,
                child: Container(
                  width: 180,
                  height: 180,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _csunGold.withValues(alpha: 0.12),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 60, 20, 56),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: _csunGold.withValues(alpha: 0.5),
                                width: 1),
                          ),
                          child: const Icon(Icons.school_rounded,
                              color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'CSUN · BargainBite',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                  letterSpacing: 0.6,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Built for Matadors on a budget',
                                style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        _StatusPill(
                          label: hasProductionOcr ? 'OCR live' : 'OCR demo',
                          color: hasProductionOcr ? _csunGold : Colors.amber,
                          dark: true,
                        ),
                        const SizedBox(width: 8),
                        _StatusPill(
                          label: hasLlm ? 'AI on' : 'AI offline',
                          color: hasLlm ? _brandGreen : Colors.white24,
                          dark: true,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        if (_imageBytes != null)
          IconButton(
            tooltip: 'Reset',
            onPressed: _isScanning ? null : _reset,
            icon: const Icon(Icons.refresh_rounded),
          ),
      ],
    );
  }

  Widget _buildPickerCard() {
    return _Surface(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _SectionHeader(
              icon: Icons.receipt_long_rounded,
              title: 'Scan your dining-hall receipt',
              subtitle:
                  'Works with the USU, Geronimo\'s, Freudian Sip, Arbor Grill,\nMatador Mercado and any off-campus restaurant.',
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _PrimaryAction(
                    icon: Icons.photo_library_outlined,
                    label: 'Upload',
                    color: _csunRed,
                    onPressed: _isScanning
                        ? null
                        : () => _pickImage(ImageSource.gallery),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _PrimaryAction(
                    icon: Icons.camera_alt_outlined,
                    label: 'Take photo',
                    color: _csunBlack,
                    onPressed: _isScanning
                        ? null
                        : () => _pickImage(ImageSource.camera),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const _CampusHints(),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCard() {
    return _Surface(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 320),
          child: Image.memory(_imageBytes!, fit: BoxFit.cover),
        ),
      ),
    );
  }

  Widget _buildSkeleton() {
    return _Surface(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: const [
                SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                SizedBox(width: 12),
                Text(
                  'Reading receipt and analysing items…',
                  style: TextStyle(
                      color: _muted, fontWeight: FontWeight.w500),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...List.generate(
              3,
              (i) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ShimmerBar(width: 200.0 + i * 40, height: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryStrip() {
    final r = _receipt!;
    final ins = _insightsResult;
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            label: 'Items',
            value: '${r.items.length}',
            icon: Icons.list_alt_rounded,
            color: _brandRed,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatTile(
            label: 'Total',
            value: '\$${r.total.toStringAsFixed(2)}',
            icon: Icons.payments_outlined,
            color: _brandGreen,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _StatTile(
            label: 'Top category',
            value: ins?.topCategory ?? '—',
            icon: Icons.trending_up_rounded,
            color: const Color(0xFF6366F1),
          ),
        ),
      ],
    );
  }

  Widget _buildInsightsCard(ReceiptInsights ins) {
    return _Surface(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _brandRed.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded,
                      color: _brandRed, size: 20),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'AI Insights',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: _ink,
                    ),
                  ),
                ),
                if (ins.usedFallback)
                  const _StatusPill(
                    label: 'Offline mode',
                    color: Color(0xFFF59E0B),
                    dark: true,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              ins.summary,
              style: const TextStyle(
                  color: _ink, height: 1.4, fontSize: 14),
            ),
            if (ins.suggestions.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'SAVE MORE NEXT TIME',
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: _muted,
                    letterSpacing: 0.8),
              ),
              const SizedBox(height: 8),
              ...ins.suggestions.map(_buildSuggestion),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSuggestion(String s) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.lightbulb_outline_rounded,
                size: 18, color: _brandGreen),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              s,
              style: const TextStyle(
                  fontSize: 13.5, color: _ink, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChart(ReceiptInsights ins) {
    if (ins.categoryTotals.isEmpty) return const SizedBox.shrink();
    final maxValue = ins.categoryTotals.first.value;
    return _Surface(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionHeader(
              icon: Icons.donut_small_rounded,
              title: 'Spend by category',
              subtitle: null,
            ),
            const SizedBox(height: 12),
            ...ins.categoryTotals.map((entry) {
              final pct = maxValue == 0 ? 0.0 : entry.value / maxValue;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            entry.key,
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: _ink),
                          ),
                        ),
                        Text(
                          '\$${entry.value.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: _ink),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: pct.clamp(0.0, 1.0),
                        minHeight: 8,
                        backgroundColor: _surface,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          _categoryColor(entry.key),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildItemsList(ReceiptInsights ins) {
    final grouped = <String, List<ReceiptItem>>{};
    for (final it in ins.classifiedItems) {
      grouped.putIfAbsent(it.category ?? 'Other', () => []).add(it);
    }
    return _Surface(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionHeader(
              icon: Icons.receipt_long_rounded,
              title: 'Items',
              subtitle: null,
            ),
            const SizedBox(height: 8),
            ...grouped.entries.expand((entry) => [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 12, 0, 6),
                    child: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _categoryColor(entry.key),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          entry.key.toUpperCase(),
                          style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: _muted),
                        ),
                      ],
                    ),
                  ),
                  ...entry.value.map(_itemRow),
                ]),
          ],
        ),
      ),
    );
  }

  Widget _itemRow(ReceiptItem it) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  it.name,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: _ink),
                ),
                if (it.quantity > 1)
                  Text(
                    '${it.quantity} × \$${it.price.toStringAsFixed(2)}',
                    style: const TextStyle(fontSize: 12, color: _muted),
                  ),
              ],
            ),
          ),
          Text(
            '\$${it.lineTotal.toStringAsFixed(2)}',
            style: const TextStyle(
                fontSize: 14, fontWeight: FontWeight.w700, color: _ink),
          ),
        ],
      ),
    );
  }

  Widget _buildRawTextCard(String text) {
    return _Surface(
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: const Icon(Icons.text_snippet_outlined, color: _muted),
          title: const Text(
            'Raw OCR text',
            style: TextStyle(
                fontSize: 14, fontWeight: FontWeight.w600, color: _ink),
          ),
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(8),
              ),
              child: SelectableText(
                text,
                style: const TextStyle(
                    fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorCard(String msg) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFCA5A5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Color(0xFFB91C1C)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(msg,
                style: const TextStyle(color: Color(0xFFB91C1C))),
          ),
        ],
      ),
    );
  }

  static Color _categoryColor(String category) {
    const palette = <String, Color>{
      'Burgers': Color(0xFFD22630),
      'Pizza': Color(0xFFEA580C),
      'Mexican': Color(0xFFCA8A04),
      'Sandwiches': Color(0xFF7C2D12),
      'Salads': Color(0xFF16A34A),
      'Asian': Color(0xFFDB2777),
      'Breakfast': Color(0xFFEAB308),
      'Sides': Color(0xFF9333EA),
      'Drinks': Color(0xFF0EA5E9),
      'Desserts': Color(0xFFEC4899),
      'Snacks': Color(0xFF8B5CF6),
      'Groceries': Color(0xFF14B8A6),
    };
    return palette[category] ?? const Color(0xFF64748B);
  }
}

// ----------------------------------------------------------------------------

class _Surface extends StatelessWidget {
  const _Surface({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: _ink),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _ink),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: const TextStyle(fontSize: 12.5, color: _muted),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _PrimaryAction extends StatelessWidget {
  const _PrimaryAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: Text(label,
          style: const TextStyle(fontWeight: FontWeight.w600)),
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(vertical: 16),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                      fontSize: 11,
                      color: _muted,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: _ink),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({
    required this.label,
    required this.color,
    this.dark = false,
  });
  final String label;
  final Color color;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: dark ? color : color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: dark ? null : Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: dark ? Colors.white : color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _ShimmerBar extends StatefulWidget {
  const _ShimmerBar({required this.width, required this.height});
  final double width;
  final double height;

  @override
  State<_ShimmerBar> createState() => _ShimmerBarState();
}

class _ShimmerBarState extends State<_ShimmerBar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final t = _ctrl.value;
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.height / 2),
            gradient: LinearGradient(
              begin: Alignment(-1 + 2 * t, 0),
              end: Alignment(1 + 2 * t, 0),
              colors: const [
                Color(0xFFEDEFF2),
                Color(0xFFF7F8FA),
                Color(0xFFEDEFF2),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CampusHints extends StatelessWidget {
  const _CampusHints();

  static const _spots = <(IconData, String)>[
    (Icons.local_cafe_rounded, 'Freudian Sip'),
    (Icons.lunch_dining_rounded, "Geronimo's"),
    (Icons.outdoor_grill_rounded, 'Arbor Grill'),
    (Icons.shopping_basket_rounded, 'Matador Mercado'),
    (Icons.fastfood_rounded, 'USU Food Court'),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          for (final spot in _spots)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: _csunRed.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                      color: _csunRed.withValues(alpha: 0.18), width: 1),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(spot.$1, size: 14, color: _csunRed),
                    const SizedBox(width: 6),
                    Text(
                      spot.$2,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _csunBlack,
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
