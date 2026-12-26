import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/doc_item_picker_sheet.dart';
import '../widgets/series_number_field.dart';
import '../widgets/supplier_picker_sheet.dart';

class MrnScreen extends StatefulWidget {
  const MrnScreen({super.key});

  @override
  State<MrnScreen> createState() => _MrnScreenState();
}

class _MrnScreenState extends State<MrnScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mrnNoCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _invoiceCtrl = TextEditingController();
  final _vehicleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _locationId;
  Supplier? _selectedSupplier;
  MrnQcStatus _qcStatus = MrnQcStatus.accepted;
  final List<DocumentLineItem> _lines = [];
  bool _initialized = false;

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
    _mrnNoCtrl.dispose();
    _supplierCtrl.dispose();
    _invoiceCtrl.dispose();
    _vehicleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _addItem() async {
    final locId = _locationId;
    if (locId == null) return;
    final line = await showDocItemPickerSheet(
      context,
      locationId: locId,
      checkAvailableStock: false,
      existingItemIds: _lines.map((e) => e.itemId).toSet(),
    );
    if (line != null && mounted) {
      setState(() => _lines.add(line));
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final pal = context.palette;
    final locId = _locationId;
    if (locId == null) return;
    if (_lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Add at least one item to this MRN.'),
          backgroundColor: pal.warning,
        ),
      );
      return;
    }

    final ctrl = SahibScope.of(context);
    final err = ctrl.postMrnDocument(
      locationId: locId,
      mrnNo: _mrnNoCtrl.text,
      supplierName: _supplierCtrl.text,
      invoiceNo: _invoiceCtrl.text,
      vehicleNo: _vehicleCtrl.text,
      qcStatus: _qcStatus,
      lines: List.of(_lines),
      notes: _notesCtrl.text,
    );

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
          _qcStatus == MrnQcStatus.accepted
              ? 'MRN posted (${_lines.length} item${_lines.length == 1 ? '' : 's'}) & stock updated.'
              : 'MRN saved on QC Hold (${_lines.length} item${_lines.length == 1 ? '' : 's'}).',
        ),
        backgroundColor:
            _qcStatus == MrnQcStatus.accepted ? pal.success : pal.warning,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final locations = ctrl.accessibleLocations;

    return Scaffold(
      appBar: AppBar(title: const Text('New MRN')),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            FormSectionCard(
              title: 'Receipt Header',
              subtitle: 'One MRN can include multiple Raw Material & Bulk items',
              icon: Icons.receipt_long_outlined,
              accentColor: pal.success,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _locationId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Receiving Centre *',
                  ),
                  items: locations
                      .map(
                        (l) => DropdownMenuItem(
                          value: l.id,
                          child: Text(l.name, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null && v != _locationId) {
                      setState(() {
                        _locationId = v;
                        _lines.clear();
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                SeriesNumberField(
                  controller: _mrnNoCtrl,
                  seriesType: SeriesType.mrn,
                  labelText: 'MRN No. *',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _invoiceCtrl,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Invoice / Challan',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _supplierCtrl,
                  textInputAction: TextInputAction.next,
                  onChanged: (v) {
                    if (_selectedSupplier != null &&
                        v.trim() != _selectedSupplier!.name) {
                      setState(() => _selectedSupplier = null);
                    }
                  },
                  decoration: InputDecoration(
                    labelText: 'Supplier / Source Party *',
                    hintText: 'Tap icon to pick or type manually',
                    suffixIcon: IconButton(
                      tooltip: 'Choose Supplier / Fetch GST',
                      icon: const Icon(Icons.business_outlined),
                      onPressed: () async {
                        final picked = await showSupplierPickerSheet(context);
                        if (picked != null && mounted) {
                          setState(() {
                            _selectedSupplier = picked;
                            _supplierCtrl.text = picked.name;
                          });
                        }
                      },
                    ),
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Supplier is required'
                      : null,
                ),
                if (_selectedSupplier != null &&
                    _selectedSupplier!.hasGstin) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: StatusBadge(
                      label:
                          'GSTIN: ${_selectedSupplier!.gstin}${_selectedSupplier!.stateName.isEmpty ? '' : ' · ${_selectedSupplier!.stateName}'}',
                      backgroundColor: pal.successSoft,
                      textColor: pal.success,
                      icon: Icons.verified_outlined,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _vehicleCtrl,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle No. (optional)',
                    hintText: 'PB-10-XX-0000',
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'QC Status',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: pal.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<MrnQcStatus>(
                    showSelectedIcon: false,
                    segments: MrnQcStatus.values
                        .map(
                          (s) => ButtonSegment(
                            value: s,
                            label: Text(s.label, maxLines: 1),
                          ),
                        )
                        .toList(),
                    selected: {_qcStatus},
                    onSelectionChanged: (s) =>
                        setState(() => _qcStatus = s.first),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _qcStatus.description,
                  style: TextStyle(fontSize: 11.5, color: pal.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Received Items (${_lines.length})',
              subtitle: 'Add all items received under this MRN',
              icon: Icons.format_list_bulleted_rounded,
              accentColor: pal.success,
              children: [
                if (_lines.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: pal.surfaceSubtle,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: pal.border),
                    ),
                    child: Text(
                      'No items added yet. Tap "Add Item" below to build the receipt list.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: pal.textSecondary),
                    ),
                  )
                else
                  for (int i = 0; i < _lines.length; i++) ...[
                    _LineItemRow(
                      line: _lines[i],
                      onRemove: () => setState(() => _lines.removeAt(i)),
                    ),
                    if (i < _lines.length - 1) const SizedBox(height: 8),
                  ],
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Item'),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Remarks',
              icon: Icons.notes_rounded,
              accentColor: pal.success,
              children: [
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Weighment / Receipt Notes (optional)',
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
                      backgroundColor: pal.success,
                      foregroundColor:
                          pal.isDark ? const Color(0xFF042214) : Colors.white,
                    ),
                    onPressed: _submit,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      _qcStatus == MrnQcStatus.accepted
                          ? 'Post MRN (${_lines.length})'
                          : 'Save QC Hold (${_lines.length})',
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

class _LineItemRow extends StatelessWidget {
  const _LineItemRow({required this.line, required this.onRemove});

  final DocumentLineItem line;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final isBulk = line.module == StockModule.bulk;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: pal.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusBadge(
                      label: isBulk ? 'Bulk' : 'Raw Mat.',
                      backgroundColor:
                          isBulk ? pal.bulkSoft : pal.rawMaterialSoft,
                      textColor: isBulk ? pal.bulk : pal.rawMaterial,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        SahibFormat.qty(line.quantity, unit: line.unit),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: pal.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  line.itemName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: pal.textPrimary,
                  ),
                ),
                Text(
                  '${line.itemCode}${line.batchNo.isNotEmpty ? ' · Batch ${line.batchNo}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, color: pal.textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Remove item',
            onPressed: onRemove,
            icon: Icon(Icons.delete_outline_rounded, color: pal.danger, size: 20),
          ),
        ],
      ),
    );
  }
}
