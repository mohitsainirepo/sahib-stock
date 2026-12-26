import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/series_number_field.dart';

class AddBulkItemScreen extends StatefulWidget {
  const AddBulkItemScreen({super.key, this.existingItem});

  final BulkItem? existingItem;

  @override
  State<AddBulkItemScreen> createState() => _AddBulkItemScreenState();
}

class _AddBulkItemScreenState extends State<AddBulkItemScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _bayCtrl = TextEditingController();
  final _capCtrl = TextEditingController(text: '10000');
  final _densityCtrl = TextEditingController(text: '1.00');
  final _lPerCmCtrl = TextEditingController(text: '50');
  final _containerSizeCtrl = TextEditingController(text: '200');
  final _openingCtrl = TextEditingController(text: '0');
  final _minCtrl = TextEditingController(text: '1500');
  final _batchCtrl = TextEditingController();

  BulkContainerType _containerType = BulkContainerType.tank;
  String? _locationId;
  String _unit = 'L';
  DateTime? _expiryDate;
  bool _initialized = false;

  static const _units = ['L', 'kg', 'MT'];

  bool get _isEditing => widget.existingItem != null;

  static String _fmtNum(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toString();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final existing = widget.existingItem;
      final ctrl = SahibScope.of(context);
      final locs = ctrl.accessibleLocations;
      if (existing != null) {
        _codeCtrl.text = existing.code;
        _nameCtrl.text = existing.name;
        _bayCtrl.text = existing.tankOrBayCode;
        _containerType = existing.containerType;
        _locationId = existing.locationId;
        _unit = _units.contains(existing.unit) ? existing.unit : 'L';
        _capCtrl.text = _fmtNum(existing.capacity);
        _densityCtrl.text = existing.densityKgPerL.toStringAsFixed(2);
        _lPerCmCtrl.text = _fmtNum(existing.litersPerCm);
        _containerSizeCtrl.text = _fmtNum(existing.defaultContainerSize);
        _openingCtrl.text = _fmtNum(existing.systemStock);
        _minCtrl.text = _fmtNum(existing.minStock);
        _batchCtrl.text = existing.batchNo;
        _expiryDate = existing.expiryDate;
      } else if (locs.isNotEmpty) {
        _locationId = ctrl.selectedLocationId ?? locs.first.id;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _bayCtrl.dispose();
    _capCtrl.dispose();
    _densityCtrl.dispose();
    _lPerCmCtrl.dispose();
    _containerSizeCtrl.dispose();
    _openingCtrl.dispose();
    _minCtrl.dispose();
    _batchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiryDate ?? DateTime(now.year + 1, now.month, now.day),
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 10),
    );
    if (picked != null) {
      setState(() => _expiryDate = picked);
    }
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final locId = _locationId;
    if (locId == null) return;

    final ctrl = SahibScope.of(context);
    final existing = widget.existingItem;
    final err = existing != null
        ? ctrl.updateBulkItem(
            id: existing.id,
            code: _codeCtrl.text,
            name: _nameCtrl.text,
            tankOrBayCode: _bayCtrl.text.trim(),
            containerType: _containerType,
            locationId: locId,
            unit: _unit,
            capacity: double.tryParse(_capCtrl.text.trim()) ?? 10000,
            densityKgPerL: double.tryParse(_densityCtrl.text.trim()) ?? 1.0,
            litersPerCm: double.tryParse(_lPerCmCtrl.text.trim()) ?? 0,
            defaultContainerSize:
                double.tryParse(_containerSizeCtrl.text.trim()) ?? 200,
            minStock: double.tryParse(_minCtrl.text.trim()) ?? 0,
            systemStock: double.tryParse(_openingCtrl.text.trim()) ?? 0,
            batchNo: _batchCtrl.text,
            expiryDate: _expiryDate,
          )
        : ctrl.addBulkItem(
            code: _codeCtrl.text,
            name: _nameCtrl.text,
            tankOrBayCode: _bayCtrl.text.trim(),
            containerType: _containerType,
            locationId: locId,
            unit: _unit,
            capacity: double.tryParse(_capCtrl.text.trim()) ?? 10000,
            densityKgPerL: double.tryParse(_densityCtrl.text.trim()) ?? 1.0,
            litersPerCm: double.tryParse(_lPerCmCtrl.text.trim()) ?? 0,
            defaultContainerSize:
                double.tryParse(_containerSizeCtrl.text.trim()) ?? 200,
            minStock: double.tryParse(_minCtrl.text.trim()) ?? 0,
            openingStock: double.tryParse(_openingCtrl.text.trim()) ?? 0,
            batchNo: _batchCtrl.text,
            expiryDate: _expiryDate,
          );

    final pal = context.palette;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: pal.danger),
      );
      return;
    }

    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? 'Updated "${_nameCtrl.text.trim()}" & logged in Audit Trail.'
              : 'Added "${_nameCtrl.text.trim()}" & logged in Audit Trail.',
        ),
        backgroundColor: pal.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final locations = ctrl.accessibleLocations;
    final density = double.tryParse(_densityCtrl.text.trim()) ?? 1.0;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Bulk Product' : 'Add Bulk Product'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            FormSectionCard(
              title: 'Bulk Formulation & Location',
              subtitle: 'Identify the product and its tank or bay',
              icon: Icons.propane_tank_outlined,
              accentColor: pal.bulk,
              children: [
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: SeriesNumberField(
                    controller: _codeCtrl,
                    seriesType: SeriesType.bulkSku,
                    tag: _containerType.shortCode,
                    labelText: 'Bulk Code / SKU *',
                    hintText: 'BK-TNK-10',
                    isEditing: _isEditing,
                  ),
                  second: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tank / Bay ID *',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: pal.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 5),
                      TextFormField(
                        controller: _bayCtrl,
                        textCapitalization: TextCapitalization.characters,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'TANK-B2',
                          isDense: true,
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Required'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Formulation Name *',
                    hintText: 'e.g., Chlorpyrifos 20% EC Bulk',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Formulation name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _locationId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Location / Tank Farm *',
                  ),
                  items: locations
                      .map(
                        (l) => DropdownMenuItem(
                          value: l.id,
                          child: Text(l.name, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _locationId = v),
                  validator: (v) => v == null ? 'Select a location' : null,
                ),
                const SizedBox(height: 14),
                Text(
                  'Container Type',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: pal.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: BulkContainerType.values.map((type) {
                    return ChoiceChip(
                      label: Text(type.label),
                      showCheckmark: false,
                      selected: _containerType == type,
                      selectedColor: pal.bulkSoft,
                      onSelected: (_) => setState(() => _containerType = type),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Capacity & Calibration',
              subtitle: 'For dip readings and L ↔ kg conversion',
              icon: Icons.straighten_rounded,
              accentColor: pal.bulk,
              children: [
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: DropdownButtonFormField<String>(
                    initialValue: _unit,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Base Unit',
                    ),
                    items: _units
                        .map(
                          (u) => DropdownMenuItem(
                            value: u,
                            child: Text(u),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _unit = v);
                    },
                  ),
                  second: TextFormField(
                    controller: _capCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Capacity ($_unit) *',
                    ),
                    validator: (v) {
                      final parsed = double.tryParse((v ?? '').trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Enter > 0';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 12),
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: TextFormField(
                    controller: _densityCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    decoration: const InputDecoration(
                      labelText: 'Density (kg/L)',
                    ),
                  ),
                  second: TextFormField(
                    controller: _lPerCmCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Dip (L per cm)',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: pal.bulkSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '1,000 L = ${SahibFormat.qty(1000 * (density <= 0 ? 1 : density), unit: 'kg')} at ${density.toStringAsFixed(2)} kg/L',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: pal.bulk,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Opening Stock & Batch',
              subtitle: 'Starting quantity and traceability details',
              icon: Icons.inventory_2_outlined,
              accentColor: pal.bulk,
              children: [
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: TextFormField(
                    controller: _openingCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Opening ($_unit)',
                    ),
                  ),
                  second: TextFormField(
                    controller: _minCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Min Alert ($_unit)',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _containerSizeCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Default Drum / IBC Size ($_unit)',
                  ),
                ),
                const SizedBox(height: 12),
                SeriesNumberField(
                  controller: _batchCtrl,
                  seriesType: SeriesType.productionBatch,
                  tag: _containerType.shortCode,
                  labelText: 'Batch No.',
                  hintText: 'PRD-2612-092',
                  required: false,
                  isEditing: _isEditing,
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 12),
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: _pickExpiryDate,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Expiry Date (Optional)',
                      prefixIcon: const Icon(Icons.event_outlined),
                      suffixIcon: _expiryDate != null
                          ? IconButton(
                              tooltip: 'Clear date',
                              icon: const Icon(Icons.close_rounded),
                              onPressed: () =>
                                  setState(() => _expiryDate = null),
                            )
                          : null,
                    ),
                    child: Text(
                      _expiryDate == null
                          ? 'Tap to select date'
                          : SahibFormat.shortDate(_expiryDate!),
                      style: TextStyle(
                        color: _expiryDate == null
                            ? pal.textMuted
                            : pal.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: pal.surface,
          border: Border(top: BorderSide(color: pal.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: pal.bulk,
                      foregroundColor: pal.onBulk,
                    ),
                    onPressed: _save,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text(
                      'Save Bulk',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
