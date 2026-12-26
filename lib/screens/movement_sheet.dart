import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/formatters.dart';
import '../core/utils/responsive.dart';
import '../models/enums.dart';

class MovementEntrySheet extends StatefulWidget {
  const MovementEntrySheet({
    super.key,
    required this.module,
    required this.itemName,
    required this.unit,
    required this.currentStock,
    required this.defaultBatchNo,
    required this.initialType,
    required this.onSubmit,
  });

  final StockModule module;
  final String itemName;
  final String unit;
  final double currentStock;
  final String defaultBatchNo;
  final MovementType initialType;
  final String? Function({
    required MovementType type,
    required double quantity,
    required String partyOrTarget,
    required String referenceNo,
    required String batchNo,
    required String notes,
  }) onSubmit;

  @override
  State<MovementEntrySheet> createState() => _MovementEntrySheetState();
}

class _MovementEntrySheetState extends State<MovementEntrySheet> {
  late MovementType _type = widget.initialType;
  final _qtyController = TextEditingController();
  final _partyController = TextEditingController();
  final _refController = TextEditingController();
  late final _batchController =
      TextEditingController(text: widget.defaultBatchNo);
  final _notesController = TextEditingController();
  String? _error;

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
    final err = widget.onSubmit(
      type: _type,
      quantity: qty,
      partyOrTarget: _partyController.text,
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
          '${widget.module.label} ${_type.label} saved & recorded in Audit Log.',
        ),
        backgroundColor: pal.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    final accent = widget.module == StockModule.bulk ? pal.bulk : pal.rawMaterial;
    final onAccent = pal.isDark ? const Color(0xFF071326) : Colors.white;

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
                          '${widget.module.label} Movement',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: accent,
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
                  'Current System Stock: ${SahibFormat.qty(widget.currentStock, unit: widget.unit)}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: pal.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SegmentedButton<MovementType>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: MovementType.inward,
                    icon: Icon(Icons.south_west_rounded, size: 17),
                    label: Text('Inward'),
                  ),
                  ButtonSegment(
                    value: MovementType.outward,
                    icon: Icon(Icons.north_east_rounded, size: 17),
                    label: Text('Outward'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) {
                  setState(() {
                    _type = selection.first;
                    _error = null;
                  });
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _qtyController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: 'Quantity (${widget.unit})',
                  prefixIcon: const Icon(Icons.scale_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _partyController,
                decoration: InputDecoration(
                  labelText: _type == MovementType.inward
                      ? 'Supplier / Source'
                      : 'Issued To (Production / Dispatch)',
                  prefixIcon: const Icon(Icons.business_outlined),
                ),
              ),
              const SizedBox(height: 12),
              ResponsiveFormRow(
                breakpoint: 420,
                first: TextField(
                  controller: _refController,
                  decoration: InputDecoration(
                    labelText: _type == MovementType.inward
                        ? 'GRN / Invoice No.'
                        : 'Issue / Slip No.',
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
                  labelText: 'Remarks / Reason (saved in Audit Log)',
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
                  backgroundColor: accent,
                  foregroundColor: onAccent,
                ),
                onPressed: _save,
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text('Record ${_type.label}'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
