import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/enums.dart';

class IssueOutSheet extends StatefulWidget {
  const IssueOutSheet({
    super.key,
    required this.module,
    required this.itemName,
    required this.unit,
    required this.currentStock,
    required this.defaultBatchNo,
    required this.defaultRefNo,
    required this.onSubmit,
  });

  final StockModule module;
  final String itemName;
  final String unit;
  final double currentStock;
  final String defaultBatchNo;
  final String defaultRefNo;
  final String? Function({
    required double quantity,
    required String partyOrTarget,
    required String referenceNo,
    required String batchNo,
    required String notes,
  }) onSubmit;

  @override
  State<IssueOutSheet> createState() => _IssueOutSheetState();
}

class _IssueOutSheetState extends State<IssueOutSheet> {
  final _qtyController = TextEditingController();
  final _partyController = TextEditingController();
  late final _refController = TextEditingController(text: widget.defaultRefNo);
  late final _batchController =
      TextEditingController(text: widget.defaultBatchNo);
  final _notesController = TextEditingController();

  String _purpose = 'Production';
  String? _error;

  static const _purposes = [
    'Production',
    'Filling',
    'Dispatch',
    'Sample',
    'Wastage',
  ];

  @override
  void dispose() {
    _qtyController.dispose();
    _partyController.dispose();
    _refController.dispose();
    _batchController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    final qty = double.tryParse(_qtyController.text.trim()) ?? 0;
    if (qty <= 0) {
      setState(() => _error = 'Enter a valid quantity greater than zero.');
      return;
    }
    final targetText = _partyController.text.trim().isEmpty
        ? _purpose
        : '$_purpose · ${_partyController.text.trim()}';
    final err = widget.onSubmit(
      quantity: qty,
      partyOrTarget: targetText,
      referenceNo: _refController.text,
      batchNo: _batchController.text,
      notes: _notesController.text,
    );
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    final pal = context.palette;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${widget.module.label} issued (${SahibFormat.qty(qty, unit: widget.unit)}) & audit-logged.',
        ),
        backgroundColor: pal.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 4,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: SingleChildScrollView(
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
                          '${widget.module.label} · Issue / Out',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: pal.danger,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.itemName,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: pal.textPrimary,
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
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: pal.surfaceSubtle,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: pal.border),
                ),
                child: Text(
                  'Available Stock: ${SahibFormat.qty(widget.currentStock, unit: widget.unit)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: pal.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Purpose',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: pal.textSecondary,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: _purposes
                    .map(
                      (p) => ChoiceChip(
                        label: Text(p),
                        showCheckmark: false,
                        selected: _purpose == p,
                        selectedColor: pal.dangerSoft,
                        onSelected: (_) => setState(() => _purpose = p),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _qtyController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Quantity to Issue (${widget.unit})',
                  prefixIcon: const Icon(Icons.north_east_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _partyController,
                decoration: const InputDecoration(
                  labelText: 'Line / Customer / Batch Ref (optional)',
                  hintText: 'e.g., Blending Line B · Batch #91',
                ),
              ),
              const SizedBox(height: 12),
              ResponsiveFormRow(
                breakpoint: 360,
                first: TextField(
                  controller: _refController,
                  decoration: const InputDecoration(
                    labelText: 'Issue Slip No.',
                  ),
                ),
                second: TextField(
                  controller: _batchController,
                  decoration: const InputDecoration(
                    labelText: 'Batch No.',
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Remarks / Reason',
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  style: TextStyle(
                    color: pal.danger,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: pal.danger,
                  foregroundColor:
                      pal.isDark ? const Color(0xFF2B0B0E) : Colors.white,
                ),
                onPressed: _save,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: const Text('Issue Stock'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
