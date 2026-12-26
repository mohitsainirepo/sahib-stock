import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class AddBulkItemScreen extends StatefulWidget {
  const AddBulkItemScreen({super.key});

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final ctrl = SahibScope.of(context);
      final locs = ctrl.accessibleLocations;
      if (locs.isNotEmpty) {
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
    final err = ctrl.addBulkItem(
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
        content: Text('Added "${_nameCtrl.text.trim()}" & recorded in Audit Log.'),
        backgroundColor: pal.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final locations = ctrl.accessibleLocations;
    final pad = Responsive.horizontalPadding(MediaQuery.sizeOf(context).width);
    final density = double.tryParse(_densityCtrl.text.trim()) ?? 1.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Bulk Tank / Product'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.fromLTRB(pad, 16, pad, 108),
          children: [
            ResponsiveContainer(
              maxWidth: 780,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FormSectionCard(
                    title: 'Bulk Formulation & Location',
                    subtitle: 'Identify the product and its assigned tank farm or bay',
                    icon: Icons.propane_tank_outlined,
                    accentColor: pal.bulk,
                    children: [
                      ResponsiveFormRow(
                        first: TextFormField(
                          controller: _codeCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Bulk Code *',
                            hintText: 'e.g., BK-HRB-09',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Bulk code is required'
                              : null,
                        ),
                        second: TextFormField(
                          controller: _bayCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Tank / Bay ID *',
                            hintText: 'e.g., TANK-B2',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Tank or bay ID is required'
                              : null,
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Formulation Name *',
                          hintText: 'e.g., Chlorpyrifos 20% EC Bulk',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Formulation name is required'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      DropdownButtonFormField<String>(
                        initialValue: _locationId,
                        decoration: const InputDecoration(
                          labelText: 'Location / Tank Farm *',
                        ),
                        items: locations
                            .map(
                              (l) => DropdownMenuItem(
                                value: l.id,
                                child: Text(l.name),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _locationId = v),
                        validator: (v) =>
                            v == null ? 'Select a location' : null,
                      ),
                      const SizedBox(height: 16),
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
                            selected: _containerType == type,
                            selectedColor: pal.bulkSoft,
                            onSelected: (_) =>
                                setState(() => _containerType = type),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FormSectionCard(
                    title: 'Capacity & Calibration',
                    subtitle: 'Used for dip readings and L ↔ kg density conversions',
                    icon: Icons.straighten_rounded,
                    accentColor: pal.bulk,
                    children: [
                      ResponsiveFormRow(
                        first: DropdownButtonFormField<String>(
                          initialValue: _unit,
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
                          decoration: InputDecoration(
                            labelText: 'Total Capacity ($_unit) *',
                          ),
                          validator: (v) {
                            final parsed = double.tryParse((v ?? '').trim());
                            if (parsed == null || parsed <= 0) {
                              return 'Enter capacity > 0';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 14),
                      ResponsiveFormRow(
                        first: TextFormField(
                          controller: _densityCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Density / Specific Gravity (kg/L)',
                          ),
                        ),
                        second: TextFormField(
                          controller: _lPerCmCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Tank Dip Factor (L per cm)',
                            hintText: '0 if not a calibrated tank',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: pal.bulkSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'Conversion preview: 1,000 L = ${SahibFormat.qty(1000 * (density <= 0 ? 1 : density), unit: 'kg')} at ${density.toStringAsFixed(2)} kg/L',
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
                        first: TextFormField(
                          controller: _openingCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Opening Stock ($_unit)',
                          ),
                        ),
                        second: TextFormField(
                          controller: _minCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Low Stock Alert ($_unit)',
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ResponsiveFormRow(
                        first: TextFormField(
                          controller: _containerSizeCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Default Drum / IBC Size ($_unit)',
                          ),
                        ),
                        second: TextFormField(
                          controller: _batchCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Initial Batch No.',
                            hintText: 'e.g., BLK-CH20-90',
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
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
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: pal.surface,
          border: Border(top: BorderSide(color: pal.border)),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: pad, vertical: 12),
            child: ResponsiveContainer(
              maxWidth: 780,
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
                        foregroundColor:
                            pal.isDark ? const Color(0xFF042220) : Colors.white,
                      ),
                      onPressed: _save,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Save Bulk Product'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
