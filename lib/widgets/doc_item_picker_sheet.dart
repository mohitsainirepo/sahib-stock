import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import 'common_widgets.dart';

/// Opens a clean bottom sheet to pick a Raw Material or Bulk item at [locationId]
/// and enter its quantity & batch for a multi-item document (MRN, Transfer, or Prod. Issue).
Future<DocumentLineItem?> showDocItemPickerSheet(
  BuildContext context, {
  required String locationId,
  required bool checkAvailableStock,
  Set<String> existingItemIds = const {},
}) {
  return showModalBottomSheet<DocumentLineItem>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _DocItemPickerSheet(
      locationId: locationId,
      checkAvailableStock: checkAvailableStock,
      existingItemIds: existingItemIds,
    ),
  );
}

class _DocItemPickerSheet extends StatefulWidget {
  const _DocItemPickerSheet({
    required this.locationId,
    required this.checkAvailableStock,
    required this.existingItemIds,
  });

  final String locationId;
  final bool checkAvailableStock;
  final Set<String> existingItemIds;

  @override
  State<_DocItemPickerSheet> createState() => _DocItemPickerSheetState();
}

class _DocItemPickerSheetState extends State<_DocItemPickerSheet> {
  StockModule _module = StockModule.rawMaterial;
  String _search = '';

  String? _selectedId;
  String _selectedCode = '';
  String _selectedName = '';
  String _selectedUnit = '';
  double _selectedAvailable = 0;

  final _qtyCtrl = TextEditingController();
  final _batchCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    _batchCtrl.dispose();
    super.dispose();
  }

  void _selectItem({
    required String id,
    required String code,
    required String name,
    required String unit,
    required double available,
    required String batchNo,
  }) {
    setState(() {
      _selectedId = id;
      _selectedCode = code;
      _selectedName = name;
      _selectedUnit = unit;
      _selectedAvailable = available;
      _batchCtrl.text = batchNo;
      _error = null;
    });
  }

  void _add() {
    if (_selectedId == null) {
      setState(() => _error = 'Tap an item from the list above.');
      return;
    }
    final qty = double.tryParse(_qtyCtrl.text.trim()) ?? 0;
    if (qty <= 0) {
      setState(() => _error = 'Enter a quantity greater than zero.');
      return;
    }
    if (widget.checkAvailableStock && qty > _selectedAvailable) {
      setState(
        () => _error =
            'Only ${SahibFormat.qty(_selectedAvailable, unit: _selectedUnit)} available.',
      );
      return;
    }
    Navigator.pop(
      context,
      DocumentLineItem(
        itemId: _selectedId!,
        itemCode: _selectedCode,
        itemName: _selectedName,
        module: _module,
        quantity: qty,
        unit: _selectedUnit,
        batchNo: _batchCtrl.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final q = _search.trim().toLowerCase();

    final rmList = ctrl.rawMaterialsAt(widget.locationId).where((e) {
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          e.code.toLowerCase().contains(q) ||
          e.category.label.toLowerCase().contains(q);
    }).toList();

    final bkList = ctrl.bulkItemsAt(widget.locationId).where((e) {
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          e.code.toLowerCase().contains(q) ||
          e.tankOrBayCode.toLowerCase().contains(q);
    }).toList();

    final isBulk = _module == StockModule.bulk;
    final accent = isBulk ? pal.bulk : pal.rawMaterial;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 4,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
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
                        'Add Item to List',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: pal.textPrimary,
                        ),
                      ),
                      Text(
                        ctrl.locationName(widget.locationId),
                        style: TextStyle(
                          fontSize: 12,
                          color: pal.textSecondary,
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
            SegmentedButton<StockModule>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: StockModule.rawMaterial,
                  icon: const Icon(Icons.science_outlined, size: 16),
                  label: Text('Raw Mat. (${rmList.length})', maxLines: 1),
                ),
                ButtonSegment(
                  value: StockModule.bulk,
                  icon: const Icon(Icons.propane_tank_outlined, size: 16),
                  label: Text('Bulk (${bkList.length})', maxLines: 1),
                ),
              ],
              selected: {_module},
              onSelectionChanged: (s) {
                setState(() {
                  _module = s.first;
                  _selectedId = null;
                  _error = null;
                });
              },
            ),
            const SizedBox(height: 10),
            TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Search item name or code...',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 230),
              child: (isBulk ? bkList.isEmpty : rmList.isEmpty)
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No ${isBulk ? 'bulk items' : 'raw materials'} at this centre.',
                          style: TextStyle(
                            fontSize: 13,
                            color: pal.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: isBulk ? bkList.length : rmList.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (ctx, i) {
                        if (isBulk) {
                          final item = bkList[i];
                          final selected = _selectedId == item.id;
                          final alreadyAdded =
                              widget.existingItemIds.contains(item.id);
                          return _PickerTile(
                            title: item.name,
                            subtitle:
                                '${item.tankOrBayCode} · Avail: ${SahibFormat.qty(item.systemStock, unit: item.unit)}',
                            badge: alreadyAdded ? 'Added' : item.code,
                            selected: selected,
                            accent: accent,
                            onTap: () => _selectItem(
                              id: item.id,
                              code: item.code,
                              name: item.name,
                              unit: item.unit,
                              available: item.systemStock,
                              batchNo: item.batchNo,
                            ),
                          );
                        } else {
                          final item = rmList[i];
                          final selected = _selectedId == item.id;
                          final alreadyAdded =
                              widget.existingItemIds.contains(item.id);
                          return _PickerTile(
                            title: item.name,
                            subtitle:
                                '${item.category.label} · Avail: ${SahibFormat.qty(item.systemStock, unit: item.unit)}',
                            badge: alreadyAdded ? 'Added' : item.code,
                            selected: selected,
                            accent: accent,
                            onTap: () => _selectItem(
                              id: item.id,
                              code: item.code,
                              name: item.name,
                              unit: item.unit,
                              available: item.systemStock,
                              batchNo: item.batchNo,
                            ),
                          );
                        }
                      },
                    ),
            ),
            if (_selectedId != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _qtyCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(
                        labelText: 'Qty ($_selectedUnit) *',
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _batchCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        labelText: 'Batch No.',
                        isDense: true,
                        suffixIcon: IconButton(
                          tooltip: 'Auto-generate batch no.',
                          icon: const Icon(Icons.auto_awesome_rounded, size: 17),
                          onPressed: () {
                            final next = _module == StockModule.bulk
                                ? ctrl.nextProductionBatch()
                                : ctrl.nextRawBatch();
                            setState(() => _batchCtrl.text = next);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: pal.danger,
                ),
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: isBulk ? pal.onBulk : pal.onPrimary,
              ),
              onPressed: _selectedId == null ? null : _add,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                _selectedId == null
                    ? 'Select an Item'
                    : 'Add $_selectedName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.selected,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final String badge;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: pal.isDark ? 0.22 : 0.10)
              : pal.surfaceSubtle,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : pal.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: pal.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: pal.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            StatusBadge(
              label: badge,
              backgroundColor: selected ? accent : pal.surface,
              textColor: selected ? (pal.isDark ? const Color(0xFF061326) : Colors.white) : pal.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
