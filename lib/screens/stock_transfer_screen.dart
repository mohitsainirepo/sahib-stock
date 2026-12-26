import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class StockTransferScreen extends StatefulWidget {
  const StockTransferScreen.rawMaterial({
    super.key,
    required RawMaterialItem this.rawMaterial,
  })  : bulkItem = null,
        module = StockModule.rawMaterial;

  const StockTransferScreen.bulk({
    super.key,
    required BulkItem this.bulkItem,
  })  : rawMaterial = null,
        module = StockModule.bulk;

  final StockModule module;
  final RawMaterialItem? rawMaterial;
  final BulkItem? bulkItem;

  @override
  State<StockTransferScreen> createState() => _StockTransferScreenState();
}

class _StockTransferScreenState extends State<StockTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _transferNoCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController();
  final _vehicleCtrl = TextEditingController();
  final _batchCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _destinationId;
  bool _initialized = false;

  String get _code =>
      widget.rawMaterial?.code ?? widget.bulkItem?.code ?? '';
  String get _itemName =>
      widget.rawMaterial?.name ?? widget.bulkItem?.name ?? '';
  String get _unit => widget.rawMaterial?.unit ?? widget.bulkItem?.unit ?? '';
  double get _availableStock =>
      widget.rawMaterial?.systemStock ?? widget.bulkItem?.systemStock ?? 0;
  String get _sourceLocationId =>
      widget.rawMaterial?.locationId ?? widget.bulkItem?.locationId ?? '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final ctrl = SahibScope.of(context);
      _transferNoCtrl.text = ctrl.nextTransferNumber();
      _batchCtrl.text =
          widget.rawMaterial?.batchNo ?? widget.bulkItem?.batchNo ?? '';
      final candidates = ctrl.allLocations
          .where((l) => l.id != _sourceLocationId)
          .toList();
      if (candidates.isNotEmpty) {
        _destinationId = candidates.first.id;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _transferNoCtrl.dispose();
    _qtyCtrl.dispose();
    _vehicleCtrl.dispose();
    _batchCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final dst = _destinationId;
    if (dst == null) return;
    final qty = double.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final ctrl = SahibScope.of(context);
    final pal = context.palette;

    final err = widget.module == StockModule.rawMaterial
        ? ctrl.transferRawMaterial(
            sourceItem: widget.rawMaterial!,
            destinationLocationId: dst,
            quantity: qty,
            transferNo: _transferNoCtrl.text,
            vehicleNo: _vehicleCtrl.text,
            batchNo: _batchCtrl.text,
            notes: _notesCtrl.text,
          )
        : ctrl.transferBulkItem(
            sourceItem: widget.bulkItem!,
            destinationLocationId: dst,
            quantity: qty,
            transferNo: _transferNoCtrl.text,
            vehicleNo: _vehicleCtrl.text,
            batchNo: _batchCtrl.text,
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
          'Transferred ${SahibFormat.qty(qty, unit: _unit)} to ${ctrl.locationName(dst)} & logged both entries.',
        ),
        backgroundColor: pal.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final accent =
        widget.module == StockModule.bulk ? pal.bulk : pal.rawMaterial;
    final destinations = ctrl.allLocations
        .where((l) => l.id != _sourceLocationId)
        .toList();

    final qty = double.tryParse(_qtyCtrl.text.trim()) ?? 0;
    final dstExistingRm = (_destinationId != null &&
            widget.module == StockModule.rawMaterial)
        ? ctrl.findRawMaterialByCodeAt(_code, _destinationId!)
        : null;
    final dstExistingBk =
        (_destinationId != null && widget.module == StockModule.bulk)
            ? ctrl.findBulkByCodeAt(_code, _destinationId!)
            : null;
    final dstHasMatch = dstExistingRm != null || dstExistingBk != null;
    final dstCurrentQty =
        dstExistingRm?.systemStock ?? dstExistingBk?.systemStock ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Stock Transfer'),
      ),
      body: destinations.isEmpty
          ? const EmptyState(
              icon: Icons.location_off_outlined,
              title: 'Add another Material Centre first',
              subtitle:
                  'Stock transfer moves items between two centres. Add a second centre from Profile & Settings → Material Centres.',
            )
          : Form(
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
                            label: '${widget.module.label} · Transfer',
                            backgroundColor: pal.primarySoft,
                            textColor: pal.primary,
                            icon: Icons.compare_arrows_rounded,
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
                            'Code $_code · Available: ${SahibFormat.qty(_availableStock, unit: _unit)}',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: pal.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  FormSectionCard(
                    title: 'Transfer Route',
                    subtitle: 'Atomically deducts source & adds to destination',
                    icon: Icons.swap_horiz_rounded,
                    accentColor: accent,
                    children: [
                      InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'From Centre (Source)',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        child: Text(
                          ctrl.locationName(_sourceLocationId),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: pal.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _destinationId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'To Centre (Destination) *',
                          prefixIcon: Icon(Icons.flag_outlined),
                        ),
                        items: destinations
                            .map(
                              (l) => DropdownMenuItem(
                                value: l.id,
                                child: Text(
                                  l.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (v) => setState(() => _destinationId = v),
                        validator: (v) =>
                            v == null ? 'Select destination centre' : null,
                      ),
                      if (_destinationId != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: pal.surfaceSubtle,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: pal.border),
                          ),
                          child: Text(
                            dstHasMatch
                                ? 'Matches existing $_code at ${ctrl.locationName(_destinationId!)} (current: ${SahibFormat.qty(dstCurrentQty, unit: _unit)}${qty > 0 ? ' → ${SahibFormat.qty(dstCurrentQty + qty, unit: _unit)}' : ''}).'
                                : 'No $_code at ${ctrl.locationName(_destinationId!)} yet — will auto-create it on transfer.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: pal.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 14),
                  FormSectionCard(
                    title: 'Transfer Slip Details',
                    subtitle: 'Quantity, vehicle, batch, and notes',
                    icon: Icons.description_outlined,
                    accentColor: accent,
                    children: [
                      ResponsiveFormRow(
                        breakpoint: 360,
                        first: TextFormField(
                          controller: _transferNoCtrl,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Transfer Slip No. *',
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Required'
                              : null,
                        ),
                        second: TextFormField(
                          controller: _qtyCtrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          textInputAction: TextInputAction.next,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            labelText: 'Transfer Qty ($_unit) *',
                          ),
                          validator: (v) {
                            final parsed = double.tryParse((v ?? '').trim());
                            if (parsed == null || parsed <= 0) {
                              return 'Enter > 0';
                            }
                            if (parsed > _availableStock) {
                              return 'Max ${SahibFormat.qty(_availableStock)}';
                            }
                            return null;
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      ResponsiveFormRow(
                        breakpoint: 360,
                        first: TextFormField(
                          controller: _vehicleCtrl,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Vehicle / Driver',
                          ),
                        ),
                        second: TextFormField(
                          controller: _batchCtrl,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Batch No.',
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _notesCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Remarks / Reason',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
      bottomNavigationBar: destinations.isEmpty
          ? null
          : Container(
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
                          onPressed: _submit,
                          icon: const Icon(Icons.compare_arrows_rounded, size: 18),
                          label: const Text(
                            'Confirm Transfer',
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
