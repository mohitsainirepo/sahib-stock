import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import 'add_bulk_item_screen.dart';
import 'add_raw_material_screen.dart';
import 'approvals_screen.dart';
import 'mrn_screen.dart';
import 'production_issue_screen.dart';
import 'stock_transfer_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onNavigateTab});

  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final user = ctrl.currentUser!;
    final pal = context.palette;
    final rawItems = ctrl.rawMaterials;
    final bulkItems = ctrl.bulkItems;
    final rawLow = rawItems.where((e) => e.isLowStock).length;
    final bulkLow = bulkItems.where((e) => e.isLowStock).length;
    final pendingCount = ctrl.pendingApprovalCount;
    final recentLogs = ctrl.auditLogs.take(5).toList();

    return ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        const LocationFilterBar(horizontalPadding: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 2),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StatusBadge(
                        label: pendingCount > 0
                            ? '$pendingCount Pending Approval${pendingCount == 1 ? '' : 's'}'
                            : 'All Counts Verified',
                        backgroundColor:
                            pendingCount > 0 ? pal.warningSoft : pal.successSoft,
                        textColor: pendingCount > 0 ? pal.warning : pal.success,
                        icon: pendingCount > 0
                            ? Icons.hourglass_top_rounded
                            : Icons.verified_outlined,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Sahib Pesticides & Fertilizer',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: pal.textPrimary,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Multi-item MRN, Transfers & Production Issues · Live book stock · Immutable audit trail.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: pal.textSecondary,
                          height: 1.35,
                        ),
                      ),
                      if (user.role.canRecordMovement) ...[
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: pal.success,
                                  side: BorderSide(
                                    color: pal.success.withValues(alpha: 0.45),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 10,
                                  ),
                                ),
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const MrnScreen(),
                                  ),
                                ),
                                child: const Text(
                                  '+ MRN',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: pal.primary,
                                  side: BorderSide(
                                    color: pal.primary.withValues(alpha: 0.45),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 10,
                                  ),
                                ),
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => const StockTransferScreen(),
                                  ),
                                ),
                                child: const Text(
                                  'Transfer',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: pal.warning,
                                  side: BorderSide(
                                    color: pal.warning.withValues(alpha: 0.45),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 10,
                                  ),
                                ),
                                onPressed: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) =>
                                        const ProductionIssueScreen(),
                                  ),
                                ),
                                child: const Text(
                                  'Prod. Issue',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ResponsiveCardGrid(
                columns: 2,
                spacing: 10,
                runSpacing: 10,
                children: [
                  MetricCard(
                    title: 'Raw Materials',
                    value: '${rawItems.length}',
                    subtitle: rawLow > 0
                        ? '$rawLow low stock'
                        : 'Tech, Solvent & more',
                    icon: Icons.science_outlined,
                    accentColor: pal.rawMaterial,
                    onTap: () => onNavigateTab(1),
                  ),
                  MetricCard(
                    title: 'Bulk Tanks',
                    value: '${bulkItems.length}',
                    subtitle: bulkLow > 0
                        ? '$bulkLow low stock'
                        : 'Dip & density ready',
                    icon: Icons.propane_tank_outlined,
                    accentColor: pal.bulk,
                    onTap: () => onNavigateTab(2),
                  ),
                  MetricCard(
                    title: 'Documents',
                    value: '${ctrl.documents.length}',
                    subtitle: 'MRN · Transfer · Issue',
                    icon: Icons.description_outlined,
                    accentColor: pal.primary,
                    onTap: () => onNavigateTab(3),
                  ),
                  MetricCard(
                    title: 'Approvals',
                    value: '$pendingCount',
                    subtitle: 'Pending review',
                    icon: Icons.fact_check_outlined,
                    accentColor: pal.warning,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ApprovalsScreen(asPage: true),
                      ),
                    ),
                  ),
                ],
              ),
              if (user.role.canManageMasterData) ...[
                const SizedBox(height: 20),
                const SectionHeader(
                  title: 'Catalog',
                  subtitle: 'Add a new raw material or bulk tank',
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AddRawMaterialScreen(),
                          ),
                        ),
                        icon: Icon(
                          Icons.add_circle_outline,
                          size: 18,
                          color: pal.rawMaterial,
                        ),
                        label: const Text(
                          'New Material',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 12,
                          ),
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AddBulkItemScreen(),
                          ),
                        ),
                        icon: Icon(
                          Icons.add_circle_outline,
                          size: 18,
                          color: pal.bulk,
                        ),
                        label: const Text(
                          'New Bulk',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              SectionHeader(
                title: 'Recent Audit Activity',
                trailing: TextButton(
                  onPressed: () => onNavigateTab(4),
                  child: const Text('View All'),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: recentLogs.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No audit logs recorded yet.',
                          style: TextStyle(color: pal.textSecondary),
                        ),
                      )
                    : Column(
                        children: [
                          for (int i = 0; i < recentLogs.length; i++) ...[
                            ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 4,
                              ),
                              leading: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: recentLogs[i].module == StockModule.bulk
                                      ? pal.bulkSoft
                                      : pal.rawMaterialSoft,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  recentLogs[i].module == StockModule.bulk
                                      ? Icons.propane_tank_outlined
                                      : (recentLogs[i].module ==
                                              StockModule.rawMaterial
                                          ? Icons.science_outlined
                                          : Icons.verified_user_outlined),
                                  size: 18,
                                  color: recentLogs[i].module == StockModule.bulk
                                      ? pal.bulk
                                      : pal.rawMaterial,
                                ),
                              ),
                              title: Text(
                                recentLogs[i].targetName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                  color: pal.textPrimary,
                                ),
                              ),
                              subtitle: Text(
                                '${recentLogs[i].beforeValue} → ${recentLogs[i].afterValue}\n${recentLogs[i].userName} · ${SahibFormat.dateTime(recentLogs[i].timestamp)}',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: pal.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                              isThreeLine: true,
                            ),
                            if (i < recentLogs.length - 1) const Divider(),
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
