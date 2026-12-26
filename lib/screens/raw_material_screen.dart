import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import 'add_raw_material_screen.dart';
import 'movement_sheet.dart';
import 'raw_material_calc_sheet.dart';

class RawMaterialScreen extends StatefulWidget {
  const RawMaterialScreen({super.key});

  @override
  State<RawMaterialScreen> createState() => _RawMaterialScreenState();
}

class _RawMaterialScreenState extends State<RawMaterialScreen> {
  RawMaterialCategory? _selectedCategory;
  String _search = '';
  bool _showMovementsTab = false;

  void _openAddScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AddRawMaterialScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final user = ctrl.currentUser!;
    final pal = context.palette;

    final items = ctrl.rawMaterials.where((item) {
      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }
      if (_search.trim().isNotEmpty) {
        final q = _search.toLowerCase();
        return item.name.toLowerCase().contains(q) ||
            item.code.toLowerCase().contains(q) ||
            item.category.label.toLowerCase().contains(q) ||
            item.batchNo.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    final rmMovements = ctrl.movements
        .where((m) => m.module == StockModule.rawMaterial)
        .toList();

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: user.role.canManageMasterData && !_showMovementsTab
          ? FloatingActionButton.extended(
              heroTag: 'add_raw_material',
              backgroundColor: pal.rawMaterial,
              foregroundColor: pal.isDark ? const Color(0xFF071326) : Colors.white,
              onPressed: _openAddScreen,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Add Material'),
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
                            icon: const Icon(Icons.inventory_2_outlined, size: 17),
                            label: Text('Stock (${items.length})'),
                          ),
                          ButtonSegment(
                            value: true,
                            icon: const Icon(Icons.swap_vert_rounded, size: 17),
                            label: Text('In/Out (${rmMovements.length})'),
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
                                hintText: 'Search Technical, Solvent, Emulsifier...',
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
                                selected: _selectedCategory == null,
                                onSelected: (_) =>
                                    setState(() => _selectedCategory = null),
                              ),
                            ),
                            ...RawMaterialCategory.values.map(
                              (cat) => Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: FilterChip(
                                  label: Text(cat.label),
                                  showCheckmark: false,
                                  selected: _selectedCategory == cat,
                                  onSelected: (_) =>
                                      setState(() => _selectedCategory = cat),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (items.isEmpty)
                        EmptyState(
                          icon: Icons.science_outlined,
                          title: 'No raw materials found',
                          subtitle: 'Try another category filter or add a new material.',
                          action: user.role.canManageMasterData
                              ? FilledButton.icon(
                                  onPressed: _openAddScreen,
                                  icon: const Icon(Icons.add_rounded),
                                  label: const Text('Add Raw Material'),
                                )
                              : null,
                        )
                      else
                        ResponsiveCardGrid(
                          columns: cols,
                          children: items
                              .map(
                                (item) => _RawMaterialCard(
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
                      if (rmMovements.isEmpty)
                        const EmptyState(
                          icon: Icons.swap_vert_rounded,
                          title: 'No raw material movements yet',
                          subtitle: 'Record an Inward or Outward entry from any item card.',
                        )
                      else
                        ResponsiveCardGrid(
                          columns: Responsive.gridColumns(
                            constraints.maxWidth,
                            maxColumns: 2,
                          ),
                          children: rmMovements.map((mv) {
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

class _RawMaterialCard extends StatelessWidget {
  const _RawMaterialCard({
    required this.item,
    required this.locationName,
    required this.canMove,
    required this.canCount,
    required this.showLowStockBadge,
  });

  final RawMaterialItem item;
  final String locationName;
  final bool canMove;
  final bool canCount;
  final bool showLowStockBadge;

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StatusBadge(
                  label: item.category.label,
                  backgroundColor: pal.rawMaterialSoft,
                  textColor: pal.rawMaterial,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    item.code,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: pal.textMuted,
                    ),
                  ),
                ),
                if (showLowStockBadge && item.isLowStock)
                  StatusBadge(
                    label: 'Low',
                    backgroundColor: pal.dangerSoft,
                    textColor: pal.danger,
                    icon: Icons.warning_amber_rounded,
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
              '$locationName · Batch ${item.batchNo}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: pal.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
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
                        Text(
                          'System Stock',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: pal.textMuted,
                          ),
                        ),
                        const SizedBox(height: 1),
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
                        'Pack: ${SahibFormat.qty(item.defaultPackSize, unit: item.unit)}',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: pal.textSecondary,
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
                              module: StockModule.rawMaterial,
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
                                  ctrl.recordRawMaterialMovement(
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
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 40),
                        ),
                        onPressed: () {
                          showModalBottomSheet<void>(
                            context: context,
                            isScrollControlled: true,
                            builder: (_) => RawMaterialCalcSheet(item: item),
                          );
                        },
                        icon: const Icon(Icons.calculate_outlined, size: 17),
                        label: const Text('Count'),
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
