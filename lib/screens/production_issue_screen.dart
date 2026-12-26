import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/doc_item_picker_sheet.dart';

class ProductionIssueScreen extends StatefulWidget {
  const ProductionIssueScreen({super.key});

  @override
  State<ProductionIssueScreen> createState() => _ProductionIssueScreenState();
}

class _ProductionIssueScreenState extends State<ProductionIssueScreen> {
  final _formKey = GlobalKey<FormState>();
  final _issueNoCtrl = TextEditingController();
  final _lineCtrl = TextEditingController(text: 'Blending Line A');
  final _batchCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  String? _locationId;
  final List<DocumentLineItem> _lines = [];
  bool _initialized = false;

  static const _quickLines = [
    'Blending Line A',
    'Blending Line B',
    'Reactor R-1',
    'Reactor R-2',
    'Granulation Unit',
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final ctrl = SahibScope.of(context);
      _issueNoCtrl.text = ctrl.nextIssueNumber();
      final locs = ctrl.accessibleLocations;
      if (locs.isNotEmpty) {
        _locationId = ctrl.selectedLocationId ?? locs.first.id;
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _issueNoCtrl.dispose();
    _lineCtrl.dispose();
    _batchCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _addItem() async {
    final locId = _locationId;
    if (locId == null) return;
    final line = await showDocItemPickerSheet(
      context,
      locationId: locId,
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
    final locId = _locationId;
    if (locId == null) return;
    if (_lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Add at least one item to issue for production.'),
          backgroundColor: pal.warning,
        ),
      );
      return;
    }

    final ctrl = SahibScope.of(context);
    final err = ctrl.postProductionIssueDocument(
      locationId: locId,
      issueNo: _issueNoCtrl.text,
      productionLine: _lineCtrl.text,
      productionBatchNo: _batchCtrl.text,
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
          'Issued ${_lines.length} item${_lines.length == 1 ? '' : 's'} to ${_lineCtrl.text.trim()} & logged.',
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
      appBar: AppBar(title: const Text('Production Issue')),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            FormSectionCard(
              title: 'Production Batch Details',
              subtitle: 'Stock is issued strictly for Production consumption',
              icon: Icons.precision_manufacturing_outlined,
              accentColor: pal.warning,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _locationId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Issuing Centre *',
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
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: TextFormField(
                    controller: _issueNoCtrl,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Issue Slip No. *',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  second: TextFormField(
                    controller: _batchCtrl,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Prod. Batch No. *',
                      hintText: 'PROD-CH20-92',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'Enter batch no.'
                        : null,
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _lineCtrl,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Production Line / Reactor *',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Required'
                      : null,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _quickLines
                      .map(
                        (line) => ChoiceChip(
                          label: Text(line),
                          showCheckmark: false,
                          selected: _lineCtrl.text == line,
                          selectedColor: pal.warningSoft,
                          onSelected: (_) =>
                              setState(() => _lineCtrl.text = line),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Items to Issue (${_lines.length})',
              subtitle: 'Add all Raw Material & Bulk items required for this batch',
              icon: Icons.format_list_bulleted_rounded,
              accentColor: pal.warning,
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
                      'No items added yet. Tap "Add Item" below to build the production issue list.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: pal.textSecondary),
                    ),
                  )
                else
                  for (int i = 0; i < _lines.length; i++) ...[
                    _IssueLineRow(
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
              accentColor: pal.warning,
              children: [
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Formulation / Issue Notes (optional)',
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
                      backgroundColor: pal.warning,
                      foregroundColor:
                          pal.isDark ? const Color(0xFF261703) : Colors.white,
                    ),
                    onPressed: _submit,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      'Issue (${_lines.length})',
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

class _IssueLineRow extends StatelessWidget {
  const _IssueLineRow({required this.line, required this.onRemove});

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
