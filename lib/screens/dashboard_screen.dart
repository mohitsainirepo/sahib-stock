import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import 'add_bulk_item_screen.dart';
import 'add_raw_material_screen.dart';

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

    return LayoutBuilder(
      builder: (context, constraints) {
        final pad = Responsive.horizontalPadding(constraints.maxWidth);
        final metricCols = constraints.maxWidth >= 920 ? 4 : 2;

        return ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            ResponsiveContainer(
              child: LocationFilterBar(horizontalPadding: pad),
            ),
            ResponsiveContainer(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 4),
                  // Minimal clean summary banner
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: LayoutBuilder(
                        builder: (context, cardBox) {
                          final wide = cardBox.maxWidth >= 600;
                          final summary = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              StatusBadge(
                                label: pendingCount > 0
                                    ? '$pendingCount Pending Approval${pendingCount == 1 ? '' : 's'}'
                                    : 'All Counts Verified',
                                backgroundColor: pendingCount > 0
                                    ? pal.warningSoft
                                    : pal.successSoft,
                                textColor: pendingCount > 0
                                    ? pal.warning
                                    : pal.success,
                                icon: pendingCount > 0
                                    ? Icons.hourglass_top_rounded
                                    : Icons.verified_outlined,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Sahib Pesticides & Fertilizer',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: pal.textPrimary,
                                  letterSpacing: -0.4,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Separate Raw Material & Bulk tracking · Live book stock visible · Every edit audit-logged.',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: pal.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          );

                          final actions = Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                onPressed: () => onNavigateTab(1),
                                icon: const Icon(Icons.science_outlined, size: 17),
                                label: const Text('Raw Materials'),
                              ),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: pal.bulk,
                                  foregroundColor: pal.isDark
                                      ? const Color(0xFF042220)
                                      : Colors.white,
                                ),
                                onPressed: () => onNavigateTab(2),
                                icon: const Icon(Icons.propane_tank_outlined, size: 17),
                                label: const Text('Bulk Stock'),
                              ),
                            ],
                          );

                          if (wide) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(child: summary),
                                const SizedBox(width: 20),
                                actions,
                              ],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              summary,
                              const SizedBox(height: 16),
                              actions,
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ResponsiveCardGrid(
                    columns: metricCols,
                    children: [
                      MetricCard(
                        title: 'Raw Materials',
                        value: '${rawItems.length}',
                        subtitle: rawLow > 0
                            ? '$rawLow low stock alert${rawLow == 1 ? '' : 's'}'
                            : 'Technical, Solvent & more',
                        icon: Icons.science_outlined,
                        accentColor: pal.rawMaterial,
                        onTap: () => onNavigateTab(1),
                      ),
                      MetricCard(
                        title: 'Bulk Tanks & Bays',
                        value: '${bulkItems.length}',
                        subtitle: bulkLow > 0
                            ? '$bulkLow low stock alert${bulkLow == 1 ? '' : 's'}'
                            : 'Dip & density tracking',
                        icon: Icons.propane_tank_outlined,
                        accentColor: pal.bulk,
                        onTap: () => onNavigateTab(2),
                      ),
                      MetricCard(
                        title: 'Pending Approvals',
                        value: '$pendingCount',
                        subtitle: 'Approval rule enforced',
                        icon: Icons.fact_check_outlined,
                        accentColor: pal.warning,
                        onTap: () => onNavigateTab(3),
                      ),
                      MetricCard(
                        title: 'Audit Entries',
                        value: '${ctrl.auditLogs.length}',
                        subtitle: 'Append-only trail',
                        icon: Icons.history_rounded,
                        accentColor: pal.primary,
                        onTap: () => onNavigateTab(4),
                      ),
                    ],
                  ),
                  if (user.role.canManageMasterData) ...[
                    const SizedBox(height: 22),
                    const SectionHeader(
                      title: 'Quick Add',
                      subtitle: 'Open full form to add a new material or bulk tank',
                    ),
                    const SizedBox(height: 10),
                    ResponsiveFormRow(
                      breakpoint: 560,
                      first: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          alignment: Alignment.centerLeft,
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AddRawMaterialScreen(),
                          ),
                        ),
                        icon: Icon(Icons.add_circle_outline, color: pal.rawMaterial),
                        label: const Text('New Raw Material'),
                      ),
                      second: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          alignment: Alignment.centerLeft,
                        ),
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const AddBulkItemScreen(),
                          ),
                        ),
                        icon: Icon(Icons.add_circle_outline, color: pal.bulk),
                        label: const Text('New Bulk Tank / Product'),
                      ),
                    ),
                  ],
                  const SizedBox(height: 22),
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
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  leading: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: recentLogs[i].module ==
                                              StockModule.bulk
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
                                      color: recentLogs[i].module ==
                                              StockModule.bulk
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
                                    '${recentLogs[i].beforeValue} → ${recentLogs[i].afterValue}\n${recentLogs[i].userName} (${recentLogs[i].userRole}) · ${SahibFormat.dateTime(recentLogs[i].timestamp)}',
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
      },
    );
  }
}
