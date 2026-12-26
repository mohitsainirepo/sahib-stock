import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../core/utils/stock_calculator.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';

class RawMaterialCalcSheet extends StatefulWidget {
  const RawMaterialCalcSheet({super.key, required this.item});

  final RawMaterialItem item;

  @override
  State<RawMaterialCalcSheet> createState() => _RawMaterialCalcSheetState();
}

class _RawMaterialCalcSheetState extends State<RawMaterialCalcSheet> {
  // Mode 0: Units + Loose, Mode 1: Gross - Tare
  int _calcMode = 0;

  late final _unitsCtrl = TextEditingController();
  late final _packSizeCtrl =
      TextEditingController(text: _trimZero(widget.item.defaultPackSize));
  late final _looseCtrl = TextEditingController();

  late final _grossCtrl = TextEditingController();
  late final _tareCtrl =
      TextEditingController(text: _trimZero(widget.item.defaultTareKg));
  final _reasonCtrl = TextEditingController();

  final List<({String label, double value})> _entries = [];

  static String _trimZero(double v) =>
      v == 0 ? '' : (v % 1 == 0 ? v.toInt().toString() : v.toString());

  @override
  void dispose() {
    _unitsCtrl.dispose();
    _packSizeCtrl.dispose();
    _looseCtrl.dispose();
    _grossCtrl.dispose();
    _tareCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  double get _totalPhysical {
    if (_entries.isNotEmpty) {
      return _entries.fold(0.0, (sum, e) => sum + e.value);
    }
    return _currentPreviewValue;
  }

  double get _currentPreviewValue {
    if (_calcMode == 0) {
      final units = double.tryParse(_unitsCtrl.text.trim()) ?? 0;
      final size = double.tryParse(_packSizeCtrl.text.trim()) ?? 0;
      final loose = double.tryParse(_looseCtrl.text.trim()) ?? 0;
      return StockCalculator.unitsPlusLoose(
        fullUnits: units,
        unitSize: size,
        looseQty: loose,
      );
    } else {
      final gross = double.tryParse(_grossCtrl.text.trim()) ?? 0;
      final tare = double.tryParse(_tareCtrl.text.trim()) ?? 0;
      return StockCalculator.grossMinusTare(
        grossWeight: gross,
        tareWeight: tare,
      );
    }
  }

  String _currentBreakdownLabel() {
    if (_calcMode == 0) {
      final units = double.tryParse(_unitsCtrl.text.trim()) ?? 0;
      final size = double.tryParse(_packSizeCtrl.text.trim()) ?? 0;
      final loose = double.tryParse(_looseCtrl.text.trim()) ?? 0;
      return '${SahibFormat.qty(units)} packs × ${SahibFormat.qty(size, unit: widget.item.unit)} + ${SahibFormat.qty(loose, unit: widget.item.unit)} loose = ${SahibFormat.qty(_currentPreviewValue, unit: widget.item.unit)}';
    } else {
      final gross = double.tryParse(_grossCtrl.text.trim()) ?? 0;
      final tare = double.tryParse(_tareCtrl.text.trim()) ?? 0;
      return 'Gross ${SahibFormat.qty(gross)} − Tare ${SahibFormat.qty(tare)} = ${SahibFormat.qty(_currentPreviewValue, unit: widget.item.unit)}';
    }
  }

  void _addLineEntry() {
    final val = _currentPreviewValue;
    if (val <= 0) return;
    setState(() {
      _entries.add((label: _currentBreakdownLabel(), value: val));
      _unitsCtrl.clear();
      _looseCtrl.clear();
      _grossCtrl.clear();
    });
  }

  void _submit() {
    final physical = _totalPhysical;
    final breakdown = _entries.isNotEmpty
        ? _entries.map((e) => e.label).toList()
        : [_currentBreakdownLabel()];

    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final err = ctrl.submitPhysicalCount(
      module: StockModule.rawMaterial,
      locationId: widget.item.locationId,
      itemId: widget.item.id,
      itemName: widget.item.name,
      unit: widget.item.unit,
      systemQty: widget.item.systemStock,
      physicalQty: physical,
      calcBreakdown: breakdown,
      reason: _reasonCtrl.text,
    );

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: pal.danger),
      );
      return;
    }

    final hasVariance = (physical - widget.item.systemStock).abs() >= 0.01;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          hasVariance
              ? 'Raw material variance submitted for Manager/Admin approval.'
              : 'Count matched book stock & verified in Audit Log.',
        ),
        backgroundColor: hasVariance ? pal.warning : pal.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final item = widget.item;
    final physical = _totalPhysical;
    final variance = physical - item.systemStock;
    final variancePct = StockCalculator.variancePercent(
      physicalQty: physical,
      systemQty: item.systemStock,
    );
    final isMatched = variance.abs() < 0.01;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 4,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Raw Material Physical Stock Calculator',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: pal.rawMaterial,
                          ),
                        ),
                        Text(
                          item.name,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: pal.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: pal.rawMaterialSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'System (Book) Stock',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: pal.textSecondary,
                            ),
                          ),
                          Text(
                            SahibFormat.qty(item.systemStock, unit: item.unit),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: pal.rawMaterial,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Physical Total',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: pal.textSecondary,
                          ),
                        ),
                        Text(
                          SahibFormat.qty(physical, unit: item.unit),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: pal.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: 0,
                    icon: Icon(Icons.inventory_2_outlined, size: 17),
                    label: Text('Packs + Loose'),
                  ),
                  ButtonSegment(
                    value: 1,
                    icon: Icon(Icons.scale_outlined, size: 17),
                    label: Text('Gross − Tare'),
                  ),
                ],
                selected: {_calcMode},
                onSelectionChanged: (s) => setState(() => _calcMode = s.first),
              ),
              const SizedBox(height: 12),
              if (_calcMode == 0) ...[
                ResponsiveFormRow(
                  breakpoint: 400,
                  first: TextField(
                    controller: _unitsCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Full Bags / Drums',
                    ),
                  ),
                  second: TextField(
                    controller: _packSizeCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Size (${item.unit})',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _looseCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Loose Quantity (${item.unit})',
                  ),
                ),
              ] else ...[
                ResponsiveFormRow(
                  breakpoint: 400,
                  first: TextField(
                    controller: _grossCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Gross Weight (${item.unit})',
                    ),
                  ),
                  second: TextField(
                    controller: _tareCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Tare Weight (${item.unit})',
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _currentPreviewValue > 0 ? _addLineEntry : null,
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  'Add to Tally (+${SahibFormat.qty(_currentPreviewValue, unit: item.unit)})',
                ),
              ),
              if (_entries.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: pal.surfaceSubtle,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: pal.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Saved Tally Lines',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: pal.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ...List.generate(_entries.length, (i) {
                        final entry = _entries[i];
                        return Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${i + 1}. ${entry.label}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: pal.textPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(Icons.delete_outline, size: 17),
                              onPressed: () {
                                setState(() => _entries.removeAt(i));
                              },
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isMatched ? pal.successSoft : pal.warningSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      isMatched
                          ? Icons.check_circle_outline_rounded
                          : Icons.warning_amber_rounded,
                      color: isMatched ? pal.success : pal.warning,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isMatched
                            ? 'Matched system stock (0 variance)'
                            : 'Variance: ${SahibFormat.qty(variance, unit: item.unit, signed: true)} (${SahibFormat.percent(variancePct)})\nRequires Manager/Admin approval before updating live stock.',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: isMatched ? pal.success : pal.warning,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _reasonCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Remarks / Reason (mandatory for variances)',
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: physical > 0 ? _submit : null,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(
                  isMatched ? 'Verify Matched Count' : 'Submit for Approval',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
