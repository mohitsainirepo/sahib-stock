import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/doc_item_picker_sheet.dart';

class StockTransferScreen extends StatefulWidget {
  const StockTransferScreen({super.key});

  @override
  State<StockTransferScreen> createState() => _StockTransferScreenState();
}

class _StockTransferScreenState extends State<StockTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final _transferNoCtrl = TextEditingController();
  final _vehicleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _sourceId;
  String? _destinationId;
  final List<DocumentLineItem> _lines = [];
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final ctrl = SahibScope.of(context);
      _transferNoCtrl.text = ctrl.nextTransferNumber();
      final locs = ctrl.accessibleLocations;
      if (locs.isNotEmpty) {
        _sourceId = ctrl.selectedLocationId ?? locs.first.id;
      }
      final dstCandidates =
          ctrl.allLocations.where((l) => l.id != _sourceId).toList();
      if (dstCandidates.isNotEmpty) {
        _destinationId = dstCandidates.first.id;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _transferNoCtrl.dispose();
    _vehicleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _addItem() async {
    final srcId = _sourceId;
    if (srcId == null) return;
    final line = await showDocItemPickerSheet(
      context,
      locationId: srcId,
      checkAvailableStock: true,
      existingItemIds: _lines.map((e) => e.itemId).toSet(),
    );
    if (line != null && mounted) {
      setState(() => _lines.add(line));
    }
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final pal = context.palette;
    final src = _sourceId;
    final dst = _destinationId;
    if (src == null || dst == null) return;
    if (_lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Add at least one item to transfer.'),
          backgroundColor: pal.warning,
        ),
      );
      return;
    }

    final ctrl = SahibScope.of(context);
    final err = ctrl.postTransferDocument(
      sourceLocationId: src,
      destinationLocationId: dst,
      transferNo: _transferNoCtrl.text,
      vehicleNo: _vehicleCtrl.text,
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
          'Transferred ${_lines.length} item${_lines.length == 1 ? '' : 's'} to ${ctrl.locationName(dst)} & logged.',
        ),
        backgroundColor: pal.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final sources = ctrl.accessibleLocations;
    final destinations =
        ctrl.allLocations.where((l) => l.id != _sourceId).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('New Stock Transfer')),
      body: destinations.isEmpty
          ? const EmptyState(
              icon: Icons.location_off_outlined,
              title: 'Add another Material Centre first',
              subtitle:
                  'Stock transfer moves items between two centres. Add a second centre in Profile & Settings → Material Centres.',
            )
          : Form(
              key: _formKey,
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: [
                  FormSectionCard(
                    title: 'Transfer Route',
                    subtitle: 'Moves multiple items together between two centres',
                    icon: Icons.compare_arrows_rounded,
                    accentColor: pal.primary,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _sourceId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'From Centre (Source) *',
                          prefixIcon: Icon(Icons.location_on_outlined),
                        ),
                        items: sources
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
                        onChanged: (v) {
                          if (v != null && v != _sourceId) {
                            setState(() {
                              _sourceId = v;
                              _lines.clear();
                              if (_destinationId == v) {
                                final alt = ctrl.allLocations
                                    .where((l) => l.id != v)
                                    .toList();
                                _destinationId =
                                    alt.isEmpty ? null : alt.first.id;
                              }
                            });
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: destinations.any((d) => d.id == _destinationId)
                            ? _destinationId
                            : destinations.first.id,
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
                      const SizedBox(height: 12),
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
                          controller: _vehicleCtrl,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Vehicle / Driver',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  FormSectionCard(
                    title: 'Items to Transfer (${_lines.length})',
                    subtitle: 'Auto-matches by code or creates items at destination',
                    icon: Icons.format_list_bulleted_rounded,
                    accentColor: pal.primary,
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
                            'No items added yet. Tap "Add Item" below to build the transfer list.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: pal.textSecondary,
                            ),
                          ),
                        )
                      else
                        for (int i = 0; i < _lines.length; i++) ...[
                          _TransferLineRow(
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
                    accentColor: pal.primary,
                    children: [
                      TextFormField(
                        controller: _notesCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Transfer Remarks (optional)',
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
                          label: Text(
                            'Transfer (${_lines.length})',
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

class _TransferLineRow extends StatelessWidget {
  const _TransferLineRow({required this.line, required this.onRemove});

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
