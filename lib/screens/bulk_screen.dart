import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import 'add_bulk_item_screen.dart';
import 'bulk_calc_sheet.dart';
import 'movement_sheet.dart';

class BulkScreen extends StatefulWidget {
  const BulkScreen({super.key});

  @override
  State<BulkScreen> createState() => _BulkScreenState();
}

class _BulkScreenState extends State<BulkScreen> {
  BulkContainerType? _selectedContainer;
  String _search = '';
  bool _showMovementsTab = false;

  void _openAddScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AddBulkItemScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final user = ctrl.currentUser!;
    final pal = context.palette;

    final items = ctrl.bulkItems.where((item) {
      if (_selectedContainer != null && item.containerType != _selectedContainer) {
        return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.toLowerCase();
        return item.name.toLowerCase().contains(q) ||
            item.tankOrBayCode.toLowerCase().contains(q) ||
            item.code.toLowerCase().contains(q) ||
            item.batchNo.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final bulkMovements =
        ctrl.movements.where((m) => m.module == StockModule.bulk).toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: user.role.canManageMasterData && !_showMovementsTab
          ? FloatingActionButton.extended(
              heroTag: 'add_bulk_item',
              backgroundColor: pal.bulk,
              foregroundColor: pal.isDark ? const Color(0xFF042220) : Colors.white,
              onPressed: _openAddScreen,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Bulk'),
            )
          : null,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final pad = Responsive.horizontalPadding(constraints.maxWidth);
          final cols = Responsive.gridColumns(constraints.maxWidth, maxColumns: 3);

          return ListView(
            padding: const EdgeInsets.only(bottom: 92),
            children: [
              ResponsiveContainer(
                child: LocationFilterBar(horizontalPadding: pad),
              ),
              ResponsiveContainer(
                padding: EdgeInsets.symmetric(horizontal: pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ResponsiveFormRow(
                      breakpoint: 640,
                      first: SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(
                            value: false,
                            icon: const Icon(Icons.propane_tank_outlined, size: 17),
                            label: Text('Tanks (${items.length})'),
                          ),
                          ButtonSegment(
                            value: true,
                            icon: const Icon(Icons.swap_vert_rounded, size: 17),
                            label: Text('In/Out (${bulkMovements.length})'),
                          ),
                        ],
                        selected: {_showMovementsTab},
                        onSelectionChanged: (s) =>
                            setState(() => _showMovementsTab = s.first),
                      ),
                      second: _showMovementsTab
                          ? const SizedBox.shrink()
                          : TextField(
                              onChanged: (v) => setState(() => _search = v),
                              decoration: const InputDecoration(
                                hintText: 'Search Tank ID, Formulation, Batch...',
                                prefixIcon: Icon(Icons.search_rounded, size: 20),
                                isDense: true,
                              ),
                            ),
                    ),
                    if (!_showMovementsTab) ...[
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: FilterChip(
                                label: const Text('All'),
                                showCheckmark: false,
                                selected: _selectedContainer == null,
                                selectedColor: pal.bulkSoft,
                                onSelected: (_) =>
                                    setState(() => _selectedContainer = null),
                              ),
                            ),
                            ...BulkContainerType.values.map(
                              (type) => Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: FilterChip(
                                  label: Text(type.label),
                                  showCheckmark: false,
                                  selected: _selectedContainer == type,
                                  selectedColor: pal.bulkSoft,
                                  onSelected: (_) =>
                                      setState(() => _selectedContainer = type),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        EmptyState(
                          icon: Icons.propane_tank_outlined,
                          title: 'No bulk tanks or items found',
                          subtitle: 'Try another container filter or add a new tank.',
                          action: user.role.canManageMasterData
                              ? FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: pal.bulk,
                                    foregroundColor: pal.isDark
                                        ? const Color(0xFF042220)
                                        : Colors.white,
                                  ),
                                  onPressed: _openAddScreen,
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Add Bulk Product'),
                                )
                              : null,
                        )
                      else
                        ResponsiveCardGrid(
                          columns: cols,
                          children: items
                              .map(
                                (item) => _BulkCard(
                                  item: item,
                                  locationName: ctrl.locationName(item.locationId),
                                  canMove: user.role.canRecordMovement,
                                  canCount: user.role.canCountStock,
                                  showLowStockBadge: ctrl.showLowStockBadges,
                                ),
                              )
                              .toList(),
                        ),
                    ] else ...[
                      const SizedBox(height: 14),
                      if (bulkMovements.isEmpty)
                        const EmptyState(
                          icon: Icons.swap_vert_rounded,
                          title: 'No bulk movements yet',
                          subtitle: 'Record an Inward or Outward entry from any bulk tank card.',
                        )
                      else
                        ResponsiveCardGrid(
                          columns: Responsive.gridColumns(
                            constraints.maxWidth,
                            maxColumns: 2,
                          ),
                          children: bulkMovements.map((mv) {
                            final isIn = mv.type == MovementType.inward;
                            return Card(
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 6,
                                ),
                                leading: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: isIn ? pal.successSoft : pal.dangerSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    isIn
                                        ? Icons.south_west_rounded
                                        : Icons.north_east_rounded,
                                    size: 19,
                                    color: isIn ? pal.success : pal.danger,
                                  ),
                                ),
                                title: Text(
                                  '${mv.itemName} (${isIn ? '+' : '-'}${SahibFormat.qty(mv.quantity, unit: mv.unit)})',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: pal.textPrimary,
                                  ),
                                ),
                                subtitle: Text(
                                  '${mv.referenceNo} · ${mv.partyOrTarget} · Batch ${mv.batchNo}\n${ctrl.locationName(mv.locationId)} · ${mv.createdByName} · ${SahibFormat.dateTime(mv.createdAt)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: pal.textSecondary,
                                    height: 1.35,
                                  ),
                                ),
                                isThreeLine: true,
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BulkCard extends StatelessWidget {
  const _BulkCard({
    required this.item,
    required this.locationName,
    required this.canMove,
    required this.canCount,
    required this.showLowStockBadge,
  });

  final BulkItem item;
  final String locationName;
  final bool canMove;
  final bool canCount;
  final bool showLowStockBadge;

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final fillPct = (item.fillFraction * 100).round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(
                  label: item.tankOrBayCode,
                  backgroundColor: pal.bulkSoft,
                  textColor: pal.bulk,
                  icon: Icons.propane_tank_outlined,
                ),
                const SizedBox(width: 6),
                StatusBadge(
                  label: '${item.densityKgPerL.toStringAsFixed(2)} kg/L',
                  backgroundColor: pal.surfaceSubtle,
                  textColor: pal.textSecondary,
                ),
                const Spacer(),
                if (showLowStockBadge && item.isLowStock)
                  StatusBadge(
                    label: 'Low',
                    backgroundColor: pal.dangerSoft,
                    textColor: pal.danger,
                    icon: Icons.warning_amber_rounded,
                  )
                else if (item.dipChart.length >= 2)
                  StatusBadge(
                    label: 'Dip',
                    backgroundColor: pal.primarySoft,
                    textColor: pal.primary,
                    icon: Icons.straighten_rounded,
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w700,
                color: pal.textPrimary,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '$locationName · ${item.containerType.label} · ${item.batchNo}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: pal.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: pal.surfaceSubtle,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: pal.border),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'System Stock',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: pal.textMuted,
                              ),
                            ),
                            Text(
                              SahibFormat.qty(item.systemStock, unit: item.unit),
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: pal.textPrimary,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$fillPct% of ${SahibFormat.qty(item.capacity, unit: item.unit)}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: pal.textPrimary,
                            ),
                          ),
                          Text(
                            'Min: ${SahibFormat.qty(item.minStock, unit: item.unit)}',
                            style: TextStyle(
                              fontSize: 11.5,
                              color: pal.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: item.fillFraction,
                      minHeight: 7,
                      backgroundColor: pal.border,
                      color: item.isLowStock ? pal.danger : pal.bulk,
                    ),
                  ),
                ],
              ),
            ),
            if (canMove || canCount) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (canMove) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 40),
                        ),
                        onPressed: () {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => MovementEntrySheet(
                              module: StockModule.bulk,
                              itemName: item.name,
                              unit: item.unit,
                              currentStock: item.systemStock,
                              defaultBatchNo: item.batchNo,
                              initialType: MovementType.inward,
                              onSubmit: ({
                                required type,
                                required quantity,
                                required partyOrTarget,
                                required referenceNo,
                                required batchNo,
                                required notes,
                              }) =>
                                  ctrl.recordBulkMovement(
                                item: item,
                                type: type,
                                quantity: quantity,
                                partyOrTarget: partyOrTarget,
                                referenceNo: referenceNo,
                                batchNo: batchNo,
                                notes: notes,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.swap_vert_rounded, size: 17),
                        label: const Text('In / Out'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (canCount)
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: pal.bulk,
                          foregroundColor: pal.isDark
                              ? const Color(0xFF042220)
                              : Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 40),
                        ),
                        onPressed: () {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => BulkCalcSheet(item: item),
                          );
                        },
                        icon: const Icon(Icons.straighten_rounded, size: 17),
                        label: const Text('Dip / Count'),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
