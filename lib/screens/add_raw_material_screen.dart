import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class AddRawMaterialScreen extends StatefulWidget {
  const AddRawMaterialScreen({super.key});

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedDefaults) {
      final ctrl = SahibScope.of(context);
      final locs = ctrl.accessibleLocations;
      if (locs.isNotEmpty) {
        _locationId = ctrl.selectedLocationId ?? locs.first.id;
      }
      _unit = _units.contains(ctrl.defaultRawUnit) ? ctrl.defaultRawUnit : 'kg';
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
    final err = ctrl.addRawMaterial(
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Raw Material'),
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
                    title: 'Basic Details',
                    subtitle: 'Code, name, and raw material classification',
                    icon: Icons.science_outlined,
                    accentColor: pal.rawMaterial,
                    children: [
                      ResponsiveFormRow(
                        first: TextFormField(
                          controller: _codeCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Item Code / SKU *',
                            hintText: 'e.g., RM-TEC-110',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Item code is required'
                              : null,
                        ),
                        second: DropdownButtonFormField<String>(
                          initialValue: _locationId,
                          decoration: const InputDecoration(
                            labelText: 'Location / Godown *',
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
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _nameCtrl,
                        textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(
                          labelText: 'Material Name *',
                          hintText: 'e.g., Chlorpyrifos Technical 94%',
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Material name is required'
                            : null,
                      ),
                      const SizedBox(height: 16),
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
                    subtitle: 'Default values pre-fill the physical stock calculator',
                    icon: Icons.inventory_2_outlined,
                    accentColor: pal.rawMaterial,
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
                          controller: _packCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Default Pack / Drum Size ($_unit)',
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      ResponsiveFormRow(
                        first: TextFormField(
                          controller: _openingCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Opening Stock ($_unit)',
                          ),
                          validator: (v) {
                            final parsed = double.tryParse((v ?? '').trim());
                            if (parsed == null || parsed < 0) {
                              return 'Enter 0 or a positive number';
                            }
                            return null;
                          },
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
                      TextFormField(
                        controller: _tareCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Default Tare Weight ($_unit)',
                          helperText: 'Optional empty drum/bag weight for net calculation',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FormSectionCard(
                    title: 'Supplier & Batch',
                    subtitle: 'Traceability metadata for audits and expiry tracking',
                    icon: Icons.verified_outlined,
                    accentColor: pal.rawMaterial,
                    children: [
                      ResponsiveFormRow(
                        first: TextFormField(
                          controller: _supplierCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Supplier Name',
                            hintText: 'e.g., Gujarat Agro Chem',
                          ),
                        ),
                        second: TextFormField(
                          controller: _batchCtrl,
                          textCapitalization: TextCapitalization.characters,
                          decoration: const InputDecoration(
                            labelText: 'Initial Batch / Lot No.',
                            hintText: 'e.g., CH-2612-A',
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
                      onPressed: _save,
                      icon: const Icon(Icons.check_rounded, size: 18),
                      label: const Text('Save Raw Material'),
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
