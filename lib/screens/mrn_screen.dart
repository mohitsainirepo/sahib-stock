import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class MrnScreen extends StatefulWidget {
  const MrnScreen.rawMaterial({
    super.key,
    required RawMaterialItem this.rawMaterial,
  })  : bulkItem = null,
        module = StockModule.rawMaterial;

  const MrnScreen.bulk({
    super.key,
    required BulkItem this.bulkItem,
  })  : rawMaterial = null,
        module = StockModule.bulk;

  final StockModule module;
  final RawMaterialItem? rawMaterial;
  final BulkItem? bulkItem;

  @override
  State<MrnScreen> createState() => _MrnScreenState();
}

class _MrnScreenState extends State<MrnScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mrnNoCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _supplierCtrl = TextEditingController();
  final _invoiceCtrl = TextEditingController();
  final _vehicleCtrl = TextEditingController();
  final _batchCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  MrnQcStatus _qcStatus = MrnQcStatus.accepted;
  bool _initialized = false;

  String get _itemName =>
      widget.rawMaterial?.name ?? widget.bulkItem?.name ?? '';
  String get _unit => widget.rawMaterial?.unit ?? widget.bulkItem?.unit ?? '';
  double get _currentStock =>
      widget.rawMaterial?.systemStock ?? widget.bulkItem?.systemStock ?? 0;
  String get _locationId =>
      widget.rawMaterial?.locationId ?? widget.bulkItem?.locationId ?? '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final ctrl = SahibScope.of(context);
      _mrnNoCtrl.text = ctrl.nextMrnNumber();
      _batchCtrl.text =
          widget.rawMaterial?.batchNo ?? widget.bulkItem?.batchNo ?? '';
      if (widget.rawMaterial != null && widget.rawMaterial!.supplier != '-') {
        _supplierCtrl.text = widget.rawMaterial!.supplier;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _mrnNoCtrl.dispose();
    _qtyCtrl.dispose();
    _supplierCtrl.dispose();
    _invoiceCtrl.dispose();
    _vehicleCtrl.dispose();
    _batchCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final qty = double.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final ctrl = SahibScope.of(context);
    final pal = context.palette;

    final err = widget.module == StockModule.rawMaterial
        ? ctrl.recordRawMaterialMrn(
            item: widget.rawMaterial!,
            quantity: qty,
            mrnNo: _mrnNoCtrl.text,
            supplierName: _supplierCtrl.text,
            invoiceNo: _invoiceCtrl.text,
            vehicleNo: _vehicleCtrl.text,
            batchNo: _batchCtrl.text,
            qcStatus: _qcStatus,
            notes: _notesCtrl.text,
          )
        : ctrl.recordBulkMrn(
            item: widget.bulkItem!,
            quantity: qty,
            mrnNo: _mrnNoCtrl.text,
            supplierName: _supplierCtrl.text,
            invoiceNo: _invoiceCtrl.text,
            vehicleNo: _vehicleCtrl.text,
            batchNo: _batchCtrl.text,
            qcStatus: _qcStatus,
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
              ? 'MRN saved — live stock updated & logged in Audit Trail.'
              : 'MRN saved on QC Hold — logged in Audit Trail without changing stock.',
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
    final accent =
        widget.module == StockModule.bulk ? pal.bulk : pal.rawMaterial;
    final qty = double.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final newStock =
        _qcStatus == MrnQcStatus.accepted ? _currentStock + qty : _currentStock;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Material Receipt Note'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusBadge(
                      label: '${widget.module.label} · MRN',
                      backgroundColor: widget.module == StockModule.bulk
                          ? pal.bulkSoft
                          : pal.rawMaterialSoft,
                      textColor: accent,
                      icon: Icons.receipt_long_outlined,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _itemName,
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w800,
                        color: pal.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${ctrl.locationName(_locationId)} · Current: ${SahibFormat.qty(_currentStock, unit: _unit)}',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: pal.textSecondary,
                      ),
                    ),
                    if (qty > 0) ...[
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _qcStatus == MrnQcStatus.accepted
                              ? pal.successSoft
                              : pal.warningSoft,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          _qcStatus == MrnQcStatus.accepted
                              ? 'After MRN: ${SahibFormat.qty(_currentStock, unit: _unit)} → ${SahibFormat.qty(newStock, unit: _unit)}'
                              : 'QC Hold: +${SahibFormat.qty(qty, unit: _unit)} logged (live stock stays ${SahibFormat.qty(_currentStock, unit: _unit)})',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: _qcStatus == MrnQcStatus.accepted
                                ? pal.success
                                : pal.warning,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Receipt Details',
              subtitle: 'Document reference, quantity, and QC status',
              icon: Icons.assignment_outlined,
              accentColor: accent,
              children: [
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: TextFormField(
                    controller: _mrnNoCtrl,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'MRN No. *',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  second: TextFormField(
                    controller: _qtyCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    textInputAction: TextInputAction.next,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      labelText: 'Received Qty ($_unit) *',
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
                const SizedBox(height: 6),
                Text(
                  _qcStatus.description,
                  style: TextStyle(fontSize: 11.5, color: pal.textMuted),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Supplier & Transport',
              subtitle: 'Invoice, vehicle, batch, and remarks',
              icon: Icons.local_shipping_outlined,
              accentColor: accent,
              children: [
                TextFormField(
                  controller: _supplierCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Supplier / Source Party *',
                    hintText: 'e.g., HPCL Specialties',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Supplier or source is required'
                      : null,
                ),
                const SizedBox(height: 12),
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: TextFormField(
                    controller: _invoiceCtrl,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Invoice / Challan No.',
                    ),
                  ),
                  second: TextFormField(
                    controller: _vehicleCtrl,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Vehicle No.',
                      hintText: 'PB-10-XX-0000',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _batchCtrl,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Batch / Lot No.',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Remarks / Weighment Note',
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
                      backgroundColor: accent,
                      foregroundColor: widget.module == StockModule.bulk
                          ? pal.onBulk
                          : pal.onPrimary,
                    ),
                    onPressed: _submit,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      _qcStatus == MrnQcStatus.accepted
                          ? 'Post MRN'
                          : 'Save QC Hold',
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
