import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../models/app_models.dart';
import '../screens/suppliers_screen.dart';
import '../state/sahib_controller.dart';
import 'common_widgets.dart';

/// Opens a searchable bottom sheet to pick a supplier from the managed Suppliers
/// list (or jump directly to Add / Fetch by GST).
Future<Supplier?> showSupplierPickerSheet(BuildContext context) {
  return showModalBottomSheet<Supplier>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => const _SupplierPickerSheet(),
  );
}

class _SupplierPickerSheet extends StatefulWidget {
  const _SupplierPickerSheet();

  @override
  State<_SupplierPickerSheet> createState() => _SupplierPickerSheetState();
}

class _SupplierPickerSheetState extends State<_SupplierPickerSheet> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final canAdd = ctrl.currentUser?.role.canManageMasterData ?? false;
    final q = _search.trim().toLowerCase();

    final suppliers = ctrl.allSuppliers.where((s) {
      if (q.isEmpty) return true;
      return s.name.toLowerCase().contains(q) ||
          s.tradeName.toLowerCase().contains(q) ||
          s.gstin.toLowerCase().contains(q) ||
          s.city.toLowerCase().contains(q);
    }).toList();

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 4,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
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
                        'Select Supplier',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: pal.textPrimary,
                        ),
                      ),
                      Text(
                        '${ctrl.allSuppliers.length} suppliers in master list',
                        style: TextStyle(
                          fontSize: 12,
                          color: pal.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (canAdd)
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final created = await Navigator.of(context).push<Supplier>(
                        MaterialPageRoute<Supplier>(
                          builder: (_) => const AddSupplierScreen(),
                        ),
                      );
                      if (created != null && context.mounted) {
                        Navigator.pop(context, created);
                      }
                    },
                    icon: const Icon(Icons.add_rounded, size: 17),
                    label: const Text('New / GST'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: const InputDecoration(
                hintText: 'Search name, GSTIN, or city...',
                prefixIcon: Icon(Icons.search_rounded, size: 20),
                isDense: true,
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 320),
              child: suppliers.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No matching suppliers found.',
                          style: TextStyle(
                            fontSize: 13,
                            color: pal.textSecondary,
                          ),
                        ),
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      itemCount: suppliers.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 6),
                      itemBuilder: (ctx, i) {
                        final s = suppliers[i];
                        return Card(
                          margin: EdgeInsets.zero,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => Navigator.pop(context, s),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: s.hasGstin
                                          ? pal.successSoft
                                          : pal.surfaceSubtle,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.business_outlined,
                                      size: 18,
                                      color: s.hasGstin
                                          ? pal.success
                                          : pal.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          s.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: pal.textPrimary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          s.hasGstin
                                              ? '${s.gstin} · ${s.stateName.isEmpty ? s.city : s.stateName}'
                                              : s.displaySubtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: pal.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (s.isGstVerified)
                                    StatusBadge(
                                      label: 'GST',
                                      backgroundColor: pal.successSoft,
                                      textColor: pal.success,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
