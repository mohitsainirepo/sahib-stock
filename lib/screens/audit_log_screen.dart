import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  StockModule? _moduleFilter;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final user = ctrl.currentUser!;
    final pal = context.palette;

    final logs = ctrl.auditLogs.where((log) {
      if (_moduleFilter != null && log.module != _moduleFilter) return false;
      if (_search.trim().isNotEmpty) {
        final q = _search.toLowerCase();
        return log.targetName.toLowerCase().contains(q) ||
            log.action.toLowerCase().contains(q) ||
            log.userName.toLowerCase().contains(q) ||
            log.reason.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final pad = Responsive.horizontalPadding(constraints.maxWidth);
        final cols = Responsive.gridColumns(constraints.maxWidth, maxColumns: 2);

        return ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            ResponsiveContainer(
              child: LocationFilterBar(horizontalPadding: pad),
            ),
            ResponsiveContainer(
              padding: EdgeInsets.symmetric(horizontal: pad),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: pal.primarySoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: pal.primary.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 16,
                          color: pal.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            user.role == UserRole.storekeeper
                                ? 'Showing your own immutable audit records.'
                                : 'Immutable Audit Trail · Append-only (cannot be edited or deleted).',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: pal.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: const InputDecoration(
                      hintText: 'Search staff, item, action, reason...',
                      prefixIcon: Icon(Icons.search_rounded, size: 20),
                      isDense: true,
                    ),
                  ),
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
                            selected: _moduleFilter == null,
                            onSelected: (_) =>
                                setState(() => _moduleFilter = null),
                          ),
                        ),
                        ...StockModule.values.map(
                          (mod) => Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: FilterChip(
                              label: Text(mod.label),
                              showCheckmark: false,
                              selected: _moduleFilter == mod,
                              selectedColor: mod == StockModule.bulk
                                  ? pal.bulkSoft
                                  : pal.primarySoft,
                              onSelected: (_) =>
                                  setState(() => _moduleFilter = mod),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (logs.isEmpty)
                    const EmptyState(
                      icon: Icons.history_rounded,
                      title: 'No matching audit records',
                      subtitle:
                          'Every stock change, count, and approval is automatically logged here.',
                    )
                  else
                    ResponsiveCardGrid(
                      columns: cols,
                      children: logs.map((log) {
                        final isBulk = log.module == StockModule.bulk;
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    StatusBadge(
                                      label: log.action,
                                      backgroundColor: isBulk
                                          ? pal.bulkSoft
                                          : pal.rawMaterialSoft,
                                      textColor:
                                          isBulk ? pal.bulk : pal.rawMaterial,
                                    ),
                                    const Spacer(),
                                    Text(
                                      log.module.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: pal.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  log.targetName,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w700,
                                    color: pal.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: pal.surfaceSubtle,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: pal.border),
                                  ),
                                  child: Text(
                                    '${log.beforeValue}  →  ${log.afterValue}',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: pal.primary,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  log.reason,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: pal.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${log.userName} (${log.userRole}) · ${log.locationId == 'all' ? 'All Locations' : ctrl.locationName(log.locationId)} · ${SahibFormat.dateTime(log.timestamp)}',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: pal.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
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
