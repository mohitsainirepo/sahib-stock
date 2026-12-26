import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class DocumentDetailScreen extends StatelessWidget {
  const DocumentDetailScreen({super.key, required this.document});

  final StockDocument document;

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;

    final isHold = document.type == DocumentType.mrn &&
        document.qcStatus == MrnQcStatus.qcHold;

    final (IconData icon, Color bg, Color fg) = switch (document.type) {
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

    return Scaffold(
      appBar: AppBar(title: Text(document.docNumber)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StatusBadge(
                        label: isHold
                            ? 'MRN · QC Hold'
                            : document.type.label,
                        backgroundColor: bg,
                        textColor: fg,
                        icon: icon,
                      ),
                      const Spacer(),
                      Text(
                        '${document.items.length} item${document.items.length == 1 ? '' : 's'}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: pal.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    document.partyOrLine,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: pal.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  _metaRow(
                    context,
                    document.type == DocumentType.transfer
                        ? 'From Centre'
                        : 'Centre',
                    ctrl.locationName(document.locationId),
                  ),
                  if (document.destinationLocationId != null)
                    _metaRow(
                      context,
                      'To Centre',
                      ctrl.locationName(document.destinationLocationId!),
                    ),
                  if (document.productionBatchNo != null)
                    _metaRow(
                      context,
                      'Prod. Batch',
                      document.productionBatchNo!,
                    ),
                  if (document.invoiceNo != null)
                    _metaRow(context, 'Invoice / Challan', document.invoiceNo!),
                  if (document.vehicleNo != null)
                    _metaRow(context, 'Vehicle No.', document.vehicleNo!),
                  if (document.qcStatus != null)
                    _metaRow(context, 'QC Status', document.qcStatus!.label),
                  _metaRow(
                    context,
                    'Recorded By',
                    '${document.createdByName} (${document.createdByRole})',
                  ),
                  _metaRow(
                    context,
                    'Date & Time',
                    SahibFormat.dateTime(document.createdAt),
                  ),
                  if (document.notes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    const Divider(),
                    const SizedBox(height: 10),
                    Text(
                      document.notes,
                      style: TextStyle(fontSize: 13, color: pal.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          SectionHeader(
            title: 'Line Items (${document.items.length})',
            subtitle: 'Quantities recorded in this document',
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < document.items.length; i++) ...[
            Builder(
              builder: (_) {
                final line = document.items[i];
                final isBulk = line.module == StockModule.bulk;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StatusBadge(
                              label: isBulk ? 'Bulk' : 'Raw Mat.',
                              backgroundColor: isBulk
                                  ? pal.bulkSoft
                                  : pal.rawMaterialSoft,
                              textColor: isBulk ? pal.bulk : pal.rawMaterial,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                line.itemCode,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: pal.textMuted,
                                ),
                              ),
                            ),
                            Text(
                              SahibFormat.qty(line.quantity, unit: line.unit),
                              style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: fg,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          line.itemName,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: pal.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Batch: ${line.batchNo.isEmpty ? '-' : line.batchNo}',
                          style: TextStyle(
                            fontSize: 12,
                            color: pal.textSecondary,
                          ),
                        ),
                        if (line.beforeQty != null && line.afterQty != null) ...[
                          const SizedBox(height: 8),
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
                              '${SahibFormat.qty(line.beforeQty!, unit: line.unit)}  →  ${SahibFormat.qty(line.afterQty!, unit: line.unit)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: pal.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
            if (i < document.items.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _metaRow(BuildContext context, String label, String value) {
    final pal = context.palette;
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 112,
            child: Text(
              label,
              style: TextStyle(fontSize: 12, color: pal.textMuted),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: pal.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
