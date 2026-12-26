import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class ApprovalsScreen extends StatefulWidget {
  const ApprovalsScreen({super.key, this.asPage = false});

  final bool asPage;

  @override
  State<ApprovalsScreen> createState() => _ApprovalsScreenState();
}

class _ApprovalsScreenState extends State<ApprovalsScreen> {
  StockModule? _moduleFilter; // null = All
  bool _showResolved = false;

  void _reviewDialog(BuildContext context, ApprovalRequest request, bool approve) {
    final noteCtrl = TextEditingController();
    final ctrl = SahibScope.of(context);
    final pal = context.palette;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approve ? 'Approve Adjustment?' : 'Reject Adjustment?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                request.itemName,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: pal.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                approve
                    ? 'Live stock will change from ${SahibFormat.qty(request.systemQty, unit: request.unit)} to ${SahibFormat.qty(request.physicalQty, unit: request.unit)}.'
                    : 'Live stock will stay at ${SahibFormat.qty(request.systemQty, unit: request.unit)}.',
                style: TextStyle(fontSize: 13, color: pal.textSecondary),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: noteCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Review Note (saved in Audit Log)',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: approve ? pal.success : pal.danger,
              foregroundColor: pal.isDark ? const Color(0xFF0A121C) : Colors.white,
            ),
            onPressed: () {
              final err = ctrl.reviewApproval(
                request: request,
                approve: approve,
                reviewNote: noteCtrl.text,
              );
              Navigator.pop(ctx);
              if (err != null) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(err), backgroundColor: pal.danger),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      approve
                          ? 'Adjustment approved, stock updated & audit-logged.'
                          : 'Adjustment rejected & logged.',
                    ),
                    backgroundColor: approve ? pal.success : pal.warning,
                  ),
                );
              }
            },
            child: Text(approve ? 'Approve' : 'Reject'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final user = ctrl.currentUser!;
    final pal = context.palette;

    final list = ctrl.approvals.where((a) {
      if (_showResolved && a.status == ApprovalStatus.pending) return false;
      if (!_showResolved && a.status != ApprovalStatus.pending) return false;
      if (_moduleFilter != null && a.module != _moduleFilter) return false;
      return true;
    }).toList();

    final body = ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        const LocationFilterBar(horizontalPadding: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.hourglass_top_rounded, size: 17),
                    label: Text('Pending', maxLines: 1),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.done_all_rounded, size: 17),
                    label: Text('Resolved', maxLines: 1),
                  ),
                ],
                selected: {_showResolved},
                onSelectionChanged: (s) =>
                    setState(() => _showResolved = s.first),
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
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: FilterChip(
                        label: const Text('Raw Material'),
                        showCheckmark: false,
                        selected: _moduleFilter == StockModule.rawMaterial,
                        onSelected: (_) => setState(
                            () => _moduleFilter = StockModule.rawMaterial),
                      ),
                    ),
                    FilterChip(
                      label: const Text('Bulk'),
                      showCheckmark: false,
                      selected: _moduleFilter == StockModule.bulk,
                      selectedColor: pal.bulkSoft,
                      onSelected: (_) =>
                          setState(() => _moduleFilter = StockModule.bulk),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (list.isEmpty)
                EmptyState(
                  icon: Icons.fact_check_outlined,
                  title: _showResolved
                      ? 'No resolved adjustments yet'
                      : 'No pending approvals',
                  subtitle: _showResolved
                      ? 'Approved or rejected variance entries will appear here.'
                      : 'All variance requests have been reviewed.',
                )
              else
                for (int i = 0; i < list.length; i++) ...[
                  Builder(
                    builder: (_) {
                      final req = list[i];
                      final isBulk = req.module == StockModule.bulk;
                      final variance = req.variance;
                      final statusBg = req.status == ApprovalStatus.approved
                          ? pal.successSoft
                          : (req.status == ApprovalStatus.rejected
                              ? pal.dangerSoft
                              : pal.warningSoft);
                      final statusFg = req.status == ApprovalStatus.approved
                          ? pal.success
                          : (req.status == ApprovalStatus.rejected
                              ? pal.danger
                              : pal.warning);

                      return Card(
                        child: Padding(
                          padding: const EdgeInsets.all(15),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: StatusBadge(
                                      label: req.module.label,
                                      backgroundColor: isBulk
                                          ? pal.bulkSoft
                                          : pal.rawMaterialSoft,
                                      textColor:
                                          isBulk ? pal.bulk : pal.rawMaterial,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge(
                                    label: req.status.label,
                                    backgroundColor: statusBg,
                                    textColor: statusFg,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 9),
                              Text(
                                req.itemName,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: pal.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${ctrl.locationName(req.locationId)} · ${req.requestedByName}\n${SahibFormat.dateTime(req.requestedAt)}',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: pal.textSecondary,
                                  height: 1.35,
                                ),
                              ),
                              const SizedBox(height: 11),
                              Container(
                                padding: const EdgeInsets.all(11),
                                decoration: BoxDecoration(
                                  color: pal.surfaceSubtle,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: pal.border),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: _qtyCol(
                                        context,
                                        'Book',
                                        SahibFormat.qty(
                                          req.systemQty,
                                          unit: req.unit,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: _qtyCol(
                                        context,
                                        'Physical',
                                        SahibFormat.qty(
                                          req.physicalQty,
                                          unit: req.unit,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: _qtyCol(
                                        context,
                                        'Variance',
                                        SahibFormat.qty(
                                          variance,
                                          unit: req.unit,
                                          signed: true,
                                        ),
                                        valueColor: variance < 0
                                            ? pal.danger
                                            : pal.success,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (req.calcBreakdown.isNotEmpty) ...[
                                const SizedBox(height: 9),
                                ...req.calcBreakdown.map(
                                  (line) => Padding(
                                    padding: const EdgeInsets.only(bottom: 2),
                                    child: Text(
                                      '• $line',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: pal.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 6),
                              Text(
                                'Reason: ${req.reason}',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w500,
                                  color: pal.textPrimary,
                                ),
                              ),
                              if (req.status == ApprovalStatus.pending &&
                                  user.role.canApprove) ...[
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: pal.danger,
                                          side: BorderSide(
                                            color: pal.danger
                                                .withValues(alpha: 0.45),
                                          ),
                                        ),
                                        onPressed: () =>
                                            _reviewDialog(context, req, false),
                                        icon: const Icon(
                                          Icons.close_rounded,
                                          size: 17,
                                        ),
                                        label: const Text('Reject'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: FilledButton.icon(
                                        style: FilledButton.styleFrom(
                                          backgroundColor: pal.success,
                                          foregroundColor: pal.isDark
                                              ? const Color(0xFF042214)
                                              : Colors.white,
                                        ),
                                        onPressed: () =>
                                            _reviewDialog(context, req, true),
                                        icon: const Icon(
                                          Icons.check_rounded,
                                          size: 17,
                                        ),
                                        label: const Text('Approve'),
                                      ),
                                    ),
                                  ],
                                ),
                              ] else if (req.status ==
                                  ApprovalStatus.pending) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Only Admin or Manager can approve variance adjustments.',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontStyle: FontStyle.italic,
                                    color: pal.textMuted,
                                  ),
                                ),
                              ] else if (req.reviewedByName != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  'Reviewed by ${req.reviewedByName} · Note: ${req.reviewNote ?? '-'}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: pal.textSecondary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  if (i < list.length - 1) const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ],
    );

    if (!widget.asPage) return body;
    return Scaffold(
      appBar: AppBar(title: const Text('Pending Approvals')),
      body: body,
    );
  }

  Widget _qtyCol(
    BuildContext context,
    String label,
    String value, {
    Color? valueColor,
  }) {
    final pal = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 11, color: pal.textMuted),
        ),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: valueColor ?? pal.textPrimary,
          ),
        ),
      ],
    );
  }
}
