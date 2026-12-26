import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import 'document_detail_screen.dart';
import 'mrn_screen.dart';
import 'production_issue_screen.dart';
import 'stock_transfer_screen.dart';

class DocsScreen extends StatefulWidget {
  const DocsScreen({super.key});

  @override
  State<DocsScreen> createState() => _DocsScreenState();
}

class _DocsScreenState extends State<DocsScreen> {
  DocumentType? _typeFilter;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final user = ctrl.currentUser!;
    final pal = context.palette;
    final canCreate = user.role.canRecordMovement;

    final docs = ctrl.documents.where((doc) {
      if (_typeFilter != null && doc.type != _typeFilter) return false;
      if (_search.trim().isNotEmpty) {
        final q = _search.toLowerCase();
        return doc.docNumber.toLowerCase().contains(q) ||
            doc.partyOrLine.toLowerCase().contains(q) ||
            (doc.productionBatchNo ?? '').toLowerCase().contains(q) ||
            doc.items.any((e) => e.itemName.toLowerCase().contains(q));
      }
      return true;
    }).toList();

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        const LocationFilterBar(horizontalPadding: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (canCreate) ...[
                Row(
                  children: [
                    Expanded(
                      child: _QuickDocButton(
                        label: 'New MRN',
                        icon: Icons.receipt_long_outlined,
                        color: pal.success,
                        bgColor: pal.successSoft,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const MrnScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickDocButton(
                        label: 'Transfer',
                        icon: Icons.compare_arrows_rounded,
                        color: pal.primary,
                        bgColor: pal.primarySoft,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const StockTransferScreen(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _QuickDocButton(
                        label: 'Prod. Issue',
                        icon: Icons.precision_manufacturing_outlined,
                        color: pal.warning,
                        bgColor: pal.warningSoft,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const ProductionIssueScreen(),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                onChanged: (v) => setState(() => _search = v),
                decoration: const InputDecoration(
                  hintText: 'Search MRN, Transfer, Batch, or Item...',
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
                        selected: _typeFilter == null,
                        onSelected: (_) => setState(() => _typeFilter = null),
                      ),
                    ),
                    ...DocumentType.values.map(
                      (type) => Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: FilterChip(
                          label: Text(type.label),
                          showCheckmark: false,
                          selected: _typeFilter == type,
                          onSelected: (_) => setState(() => _typeFilter = type),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (docs.isEmpty)
                const EmptyState(
                  icon: Icons.description_outlined,
                  title: 'No documents found',
                  subtitle:
                      'Create a multi-item MRN, Stock Transfer, or Production Issue above.',
                )
              else
                for (int i = 0; i < docs.length; i++) ...[
                  _DocumentCard(
                    doc: docs[i],
                    centreName: ctrl.locationName(docs[i].locationId),
                  ),
                  if (i < docs.length - 1) const SizedBox(height: 10),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickDocButton extends StatelessWidget {
  const _QuickDocButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: pal.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocumentCard extends StatelessWidget {
  const _DocumentCard({required this.doc, required this.centreName});

  final StockDocument doc;
  final String centreName;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final isHold =
        doc.type == DocumentType.mrn && doc.qcStatus == MrnQcStatus.qcHold;

    final (IconData icon, Color bg, Color fg) = switch (doc.type) {
      DocumentType.mrn => (
          Icons.receipt_long_outlined,
          isHold ? pal.warningSoft : pal.successSoft,
          isHold ? pal.warning : pal.success,
        ),
      DocumentType.transfer => (
          Icons.compare_arrows_rounded,
          pal.primarySoft,
          pal.primary,
        ),
      DocumentType.productionIssue => (
          Icons.precision_manufacturing_outlined,
          pal.warningSoft,
          pal.warning,
        ),
    };

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DocumentDetailScreen(document: doc),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(15),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  StatusBadge(
                    label: isHold ? 'MRN · QC Hold' : doc.type.label,
                    backgroundColor: bg,
                    textColor: fg,
                    icon: icon,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      doc.docNumber,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: pal.textMuted,
                      ),
                    ),
                  ),
                  StatusBadge(
                    label:
                        '${doc.items.length} item${doc.items.length == 1 ? '' : 's'}',
                    backgroundColor: pal.surfaceSubtle,
                    textColor: pal.textPrimary,
                  ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                doc.partyOrLine,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: pal.textPrimary,
                ),
              ),
              if (doc.productionBatchNo != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Batch: ${doc.productionBatchNo}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: pal.warning,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              ...doc.items.take(3).map(
                    (line) => Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '• ${line.itemName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: pal.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            SahibFormat.qty(line.quantity, unit: line.unit),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: pal.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              if (doc.items.length > 3)
                Text(
                  '+${doc.items.length - 3} more item(s)',
                  style: TextStyle(fontSize: 11.5, color: pal.textMuted),
                ),
              const SizedBox(height: 8),
              Text(
                '$centreName · ${doc.createdByName} · ${SahibFormat.dateTime(doc.createdAt)}',
                style: TextStyle(fontSize: 11, color: pal.textMuted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
