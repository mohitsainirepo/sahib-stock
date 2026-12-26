import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../core/utils/stock_calculator.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';

class BulkCalcSheet extends StatefulWidget {
  const BulkCalcSheet({super.key, required this.item});

  final BulkItem item;

  @override
  State<BulkCalcSheet> createState() => _BulkCalcSheetState();
}

class _BulkCalcSheetState extends State<BulkCalcSheet> {
  // 0: Tank Dip, 1: Density (L <-> kg), 2: Containers + Partial, 3: Gross - Tare
  late int _calcMode = widget.item.containerType == BulkContainerType.tank ? 0 : 2;

  final _dipCmCtrl = TextEditingController();
  late final _litersPerCmCtrl = TextEditingController(
    text: _trimZero(widget.item.litersPerCm),
  );
  late final _densityCtrl = TextEditingController(
    text: widget.item.densityKgPerL.toStringAsFixed(2),
  );

  // Density converter mode
  final _densityInputCtrl = TextEditingController();
  bool _convertLitersToKg = true;

  // Containers + partial
  final _containersCtrl = TextEditingController();
  late final _containerSizeCtrl = TextEditingController(
    text: _trimZero(widget.item.defaultContainerSize),
  );
  final _partialCtrl = TextEditingController();

  // Gross - Tare
  final _grossCtrl = TextEditingController();
  final _tareCtrl = TextEditingController();

  final _reasonCtrl = TextEditingController();
  final List<({String label, double value})> _entries = [];

  static String _trimZero(double v) =>
      v == 0 ? '' : (v % 1 == 0 ? v.toInt().toString() : v.toString());

  @override
  void dispose() {
    _dipCmCtrl.dispose();
    _litersPerCmCtrl.dispose();
    _densityCtrl.dispose();
    _densityInputCtrl.dispose();
    _containersCtrl.dispose();
    _containerSizeCtrl.dispose();
    _partialCtrl.dispose();
    _grossCtrl.dispose();
    _tareCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  double get _density =>
      double.tryParse(_densityCtrl.text.trim()) ?? widget.item.densityKgPerL;

  double get _currentPreviewValue {
    final item = widget.item;
    switch (_calcMode) {
      case 0:
        final dipCm = double.tryParse(_dipCmCtrl.text.trim()) ?? 0;
        final lPerCm = double.tryParse(_litersPerCmCtrl.text.trim()) ?? 0;
        final liters = StockCalculator.tankDipToLiters(
          dipCm: dipCm,
          litersPerCm: lPerCm,
          dipChart: item.dipChart,
          maxCapacityL: item.unit == 'L' ? item.capacity : null,
        );
        return item.unit == 'kg'
            ? StockCalculator.litersToKg(liters: liters, densityKgPerL: _density)
            : liters;
      case 1:
        final input = double.tryParse(_densityInputCtrl.text.trim()) ?? 0;
        final converted = _convertLitersToKg
            ? StockCalculator.litersToKg(liters: input, densityKgPerL: _density)
            : StockCalculator.kgToLiters(kg: input, densityKgPerL: _density);
        if (item.unit == 'L') {
          return _convertLitersToKg ? input : converted;
        }
        return _convertLitersToKg ? converted : input;
      case 2:
        final count = double.tryParse(_containersCtrl.text.trim()) ?? 0;
        final size = double.tryParse(_containerSizeCtrl.text.trim()) ?? 0;
        final partial = double.tryParse(_partialCtrl.text.trim()) ?? 0;
        return StockCalculator.unitsPlusLoose(
          fullUnits: count,
          unitSize: size,
          looseQty: partial,
        );
      default:
        final gross = double.tryParse(_grossCtrl.text.trim()) ?? 0;
        final tare = double.tryParse(_tareCtrl.text.trim()) ?? 0;
        return StockCalculator.grossMinusTare(
          grossWeight: gross,
          tareWeight: tare,
        );
    }
  }

  String _currentBreakdownLabel() {
    final item = widget.item;
    switch (_calcMode) {
      case 0:
        final dipCm = double.tryParse(_dipCmCtrl.text.trim()) ?? 0;
        final source = item.dipChart.length >= 2 ? 'dip chart' : 'linear L/cm';
        final val = _currentPreviewValue;
        final eqKg = item.unit == 'L'
            ? ' (eq. ${SahibFormat.qty(StockCalculator.litersToKg(liters: val, densityKgPerL: _density), unit: 'kg')})'
            : '';
        return '${item.tankOrBayCode} Dip ${SahibFormat.qty(dipCm, unit: 'cm')} ($source) → ${SahibFormat.qty(val, unit: item.unit)}$eqKg';
      case 1:
        final input = double.tryParse(_densityInputCtrl.text.trim()) ?? 0;
        final dStr = _density.toStringAsFixed(2);
        if (_convertLitersToKg) {
          final kg = StockCalculator.litersToKg(
            liters: input,
            densityKgPerL: _density,
          );
          return '${SahibFormat.qty(input, unit: 'L')} × $dStr density = ${SahibFormat.qty(kg, unit: 'kg')}';
        } else {
          final l = StockCalculator.kgToLiters(
            kg: input,
            densityKgPerL: _density,
          );
          return '${SahibFormat.qty(input, unit: 'kg')} ÷ $dStr density = ${SahibFormat.qty(l, unit: 'L')}';
        }
      case 2:
        final count = double.tryParse(_containersCtrl.text.trim()) ?? 0;
        final size = double.tryParse(_containerSizeCtrl.text.trim()) ?? 0;
        final partial = double.tryParse(_partialCtrl.text.trim()) ?? 0;
        return '${SahibFormat.qty(count)} × ${SahibFormat.qty(size, unit: item.unit)} + ${SahibFormat.qty(partial, unit: item.unit)} partial = ${SahibFormat.qty(_currentPreviewValue, unit: item.unit)}';
      default:
        final gross = double.tryParse(_grossCtrl.text.trim()) ?? 0;
        final tare = double.tryParse(_tareCtrl.text.trim()) ?? 0;
        return 'Gross ${SahibFormat.qty(gross)} − Tare ${SahibFormat.qty(tare)} = ${SahibFormat.qty(_currentPreviewValue, unit: item.unit)}';
    }
  }

  double get _totalPhysical {
    if (_entries.isNotEmpty) {
      return _entries.fold(0.0, (sum, e) => sum + e.value);
    }
    return _currentPreviewValue;
  }

  void _addLineEntry() {
    final val = _currentPreviewValue;
    if (val <= 0) return;
    setState(() {
      _entries.add((label: _currentBreakdownLabel(), value: val));
      _dipCmCtrl.clear();
      _densityInputCtrl.clear();
      _containersCtrl.clear();
      _partialCtrl.clear();
      _grossCtrl.clear();
      _tareCtrl.clear();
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
      module: StockModule.bulk,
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
              ? 'Bulk variance submitted for Manager/Admin approval.'
              : 'Bulk count matched book stock & verified in Audit Log.',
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

    final altDensityText = item.unit == 'L'
        ? '${SahibFormat.qty(StockCalculator.litersToKg(liters: physical, densityKgPerL: _density), unit: 'kg')} eq.'
        : '${SahibFormat.qty(StockCalculator.kgToLiters(kg: physical, densityKgPerL: _density), unit: 'L')} eq.';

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
                          'Bulk Physical Calculator · ${item.tankOrBayCode}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: pal.bulk,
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
                  color: pal.bulkSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'System Stock',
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
                              color: pal.bulk,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Physical ($altDensityText)',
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
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _modeChip(context, 0, 'Tank Dip', Icons.straighten_rounded),
                    const SizedBox(width: 6),
                    _modeChip(context, 1, 'Density L↔kg', Icons.science_outlined),
                    const SizedBox(width: 6),
                    _modeChip(
                      context,
                      2,
                      'Containers',
                      Icons.propane_tank_outlined,
                    ),
                    const SizedBox(width: 6),
                    _modeChip(context, 3, 'Gross − Tare', Icons.scale_outlined),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (_calcMode == 0) ...[
                ResponsiveFormRow(
                  breakpoint: 400,
                  first: TextField(
                    controller: _dipCmCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Dip Reading (cm)',
                      prefixIcon: Icon(Icons.straighten_rounded),
                    ),
                  ),
                  second: TextField(
                    controller: _densityCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Density (kg/L)',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                if (item.dipChart.length >= 2)
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: pal.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: pal.border),
                    ),
                    child: Text(
                      'Using calibrated dip chart (${item.dipChart.length} points, 0–${item.dipChart.last.cm.toInt()} cm → ${SahibFormat.qty(item.dipChart.last.liters, unit: 'L')}).',
                      style: TextStyle(
                        fontSize: 12,
                        color: pal.textSecondary,
                      ),
                    ),
                  )
                else
                  TextField(
                    controller: _litersPerCmCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Tank Calibration (Litres per cm)',
                    ),
                  ),
              ] else if (_calcMode == 1) ...[
                SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: true, label: Text('Litres → kg')),
                    ButtonSegment(value: false, label: Text('kg → Litres')),
                  ],
                  selected: {_convertLitersToKg},
                  onSelectionChanged: (s) =>
                      setState(() => _convertLitersToKg = s.first),
                ),
                const SizedBox(height: 10),
                ResponsiveFormRow(
                  breakpoint: 400,
                  first: TextField(
                    controller: _densityInputCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: _convertLitersToKg ? 'Volume (L)' : 'Weight (kg)',
                    ),
                  ),
                  second: TextField(
                    controller: _densityCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Density (kg/L)',
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _currentBreakdownLabel(),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: pal.bulk,
                  ),
                ),
              ] else if (_calcMode == 2) ...[
                ResponsiveFormRow(
                  breakpoint: 400,
                  first: TextField(
                    controller: _containersCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Full Drums / IBCs',
                    ),
                  ),
                  second: TextField(
                    controller: _containerSizeCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Capacity (${item.unit})',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _partialCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Partial / Loose (${item.unit})',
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
                style: OutlinedButton.styleFrom(
                  foregroundColor: pal.bulk,
                  side: BorderSide(color: pal.bulk.withValues(alpha: 0.5)),
                ),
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
                        'Saved Bulk Readings',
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
                            ? 'Matched system bulk stock (0 variance)'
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
                  labelText: 'Remarks / Dip Note (saved in Audit Log)',
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: pal.bulk,
                  foregroundColor:
                      pal.isDark ? const Color(0xFF042220) : Colors.white,
                ),
                onPressed: physical > 0 ? _submit : null,
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(
                  isMatched ? 'Verify Matched Bulk Count' : 'Submit Bulk Variance',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _modeChip(
    BuildContext context,
    int mode,
    String label,
    IconData icon,
  ) {
    final pal = context.palette;
    final selected = _calcMode == mode;
    return ChoiceChip(
      showCheckmark: false,
      avatar: Icon(
        icon,
        size: 16,
        color: selected ? pal.bulk : pal.textSecondary,
      ),
      label: Text(label),
      selected: selected,
      selectedColor: pal.bulkSoft,
      onSelected: (_) => setState(() => _calcMode = mode),
    );
  }
}
