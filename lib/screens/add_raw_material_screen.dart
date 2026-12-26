import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/series_number_field.dart';
import '../widgets/supplier_picker_sheet.dart';

class AddRawMaterialScreen extends StatefulWidget {
  const AddRawMaterialScreen({super.key, this.existingItem});

  final RawMaterialItem? existingItem;

  @override
  State<AddRawMaterialScreen> createState() => _AddRawMaterialScreenState();
}

class _AddRawMaterialScreenState extends State<AddRawMaterialScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _packCtrl = TextEditingController(text: '50');
  final _tareCtrl = TextEditingController(text: '0');
  final _openingCtrl = TextEditingController(text: '0');
  final _minCtrl = TextEditingController(text: '200');
  final _supplierCtrl = TextEditingController();
  final _batchCtrl = TextEditingController();

  RawMaterialCategory _category = RawMaterialCategory.technical;
  String? _locationId;
  String _unit = 'kg';
  DateTime? _expiryDate;
  bool _initializedDefaults = false;

  static const _units = ['kg', 'g', 'L', 'mL', 'MT', 'pcs'];

  bool get _isEditing => widget.existingItem != null;

  static String _fmtNum(double v) =>
      v % 1 == 0 ? v.toInt().toString() : v.toString();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedDefaults) {
      final existing = widget.existingItem;
      final ctrl = SahibScope.of(context);
      final locs = ctrl.accessibleLocations;
      if (existing != null) {
        _codeCtrl.text = existing.code;
        _nameCtrl.text = existing.name;
        _category = existing.category;
        _locationId = existing.locationId;
        _unit = _units.contains(existing.unit) ? existing.unit : 'kg';
        _packCtrl.text = _fmtNum(existing.defaultPackSize);
        _tareCtrl.text = _fmtNum(existing.defaultTareKg);
        _openingCtrl.text = _fmtNum(existing.systemStock);
        _minCtrl.text = _fmtNum(existing.minStock);
        _supplierCtrl.text = existing.supplier == '-' ? '' : existing.supplier;
        _batchCtrl.text = existing.batchNo;
        _expiryDate = existing.expiryDate;
      } else {
        if (locs.isNotEmpty) {
          _locationId = ctrl.selectedLocationId ?? locs.first.id;
        }
        _unit = _units.contains(ctrl.defaultRawUnit) ? ctrl.defaultRawUnit : 'kg';
      }
      _initializedDefaults = true;
    }
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _nameCtrl.dispose();
    _packCtrl.dispose();
    _tareCtrl.dispose();
    _openingCtrl.dispose();
    _minCtrl.dispose();
    _supplierCtrl.dispose();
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
        ? ctrl.updateRawMaterial(
            id: existing.id,
            code: _codeCtrl.text,
            name: _nameCtrl.text,
            category: _category,
            locationId: locId,
            unit: _unit,
            defaultPackSize: double.tryParse(_packCtrl.text.trim()) ?? 50,
            defaultTareKg: double.tryParse(_tareCtrl.text.trim()) ?? 0,
            minStock: double.tryParse(_minCtrl.text.trim()) ?? 0,
            systemStock: double.tryParse(_openingCtrl.text.trim()) ?? 0,
            supplier: _supplierCtrl.text,
            batchNo: _batchCtrl.text,
            expiryDate: _expiryDate,
          )
        : ctrl.addRawMaterial(
            code: _codeCtrl.text,
            name: _nameCtrl.text,
            category: _category,
            locationId: locId,
            unit: _unit,
            defaultPackSize: double.tryParse(_packCtrl.text.trim()) ?? 50,
            defaultTareKg: double.tryParse(_tareCtrl.text.trim()) ?? 0,
            minStock: double.tryParse(_minCtrl.text.trim()) ?? 0,
            openingStock: double.tryParse(_openingCtrl.text.trim()) ?? 0,
            supplier: _supplierCtrl.text,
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

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Raw Material' : 'Add Raw Material'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            FormSectionCard(
              title: 'Basic Details',
              subtitle: 'Code, location, name, and category',
              icon: Icons.science_outlined,
              accentColor: pal.rawMaterial,
              children: [
                SeriesNumberField(
                  controller: _codeCtrl,
                  seriesType: SeriesType.rawSku,
                  tag: _category.shortCode,
                  labelText: 'Item Code / SKU *',
                  hintText: 'e.g., RM-TEC-110',
                  isEditing: _isEditing,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Material Name *',
                    hintText: 'e.g., Chlorpyrifos Technical 94%',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Material name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _locationId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Location / Godown *',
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
                  'Category',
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
                  children: RawMaterialCategory.values.map((cat) {
                    return ChoiceChip(
                      label: Text(cat.label),
                      showCheckmark: false,
                      selected: _category == cat,
                      onSelected: (_) => setState(() => _category = cat),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Stock & Packing',
              subtitle: 'Pre-fills the physical stock calculator',
              icon: Icons.inventory_2_outlined,
              accentColor: pal.rawMaterial,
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
                    controller: _packCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: 'Pack Size ($_unit)',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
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
                    validator: (v) {
                      final parsed = double.tryParse((v ?? '').trim());
                      if (parsed == null || parsed < 0) {
                        return 'Enter 0 or more';
                      }
                      return null;
                    },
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
                  controller: _tareCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Default Tare Weight ($_unit)',
                    helperText: 'Optional empty drum/bag weight',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Supplier & Batch',
              subtitle: 'Traceability metadata for audits and expiry',
              icon: Icons.verified_outlined,
              accentColor: pal.rawMaterial,
              children: [
                TextFormField(
                  controller: _supplierCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    labelText: 'Supplier Name',
                    hintText: 'e.g., Gujarat Agro Chem',
                    suffixIcon: IconButton(
                      tooltip: 'Choose from Suppliers',
                      icon: const Icon(Icons.business_outlined),
                      onPressed: () async {
                        final picked = await showSupplierPickerSheet(context);
                        if (picked != null && mounted) {
                          setState(() => _supplierCtrl.text = picked.name);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SeriesNumberField(
                  controller: _batchCtrl,
                  seriesType: SeriesType.rawBatch,
                  tag: _category.shortCode,
                  labelText: 'Initial Batch / Lot No.',
                  hintText: 'e.g., RMB-2612-001',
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
                    onPressed: _save,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text(
                      'Save Material',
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
