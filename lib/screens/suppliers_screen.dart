import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/responsive.dart';
import '../models/app_models.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class SuppliersScreen extends StatefulWidget {
  const SuppliersScreen({super.key});

  @override
  State<SuppliersScreen> createState() => _SuppliersScreenState();
}

class _SuppliersScreenState extends State<SuppliersScreen> {
  String _search = '';

  void _confirmDelete(BuildContext context, Supplier sup) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Supplier?'),
        content: Text(
          'Remove "${sup.name}" from the supplier master? Historical MRNs will keep their recorded supplier name.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: pal.danger,
              foregroundColor:
                  pal.isDark ? const Color(0xFF2B0B0E) : Colors.white,
            ),
            onPressed: () {
              final err = ctrl.deleteSupplier(sup);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    err ?? 'Deleted "${sup.name}" & logged in Audit Trail.',
                  ),
                  backgroundColor: err != null ? pal.danger : pal.success,
                ),
              );
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final canManage = ctrl.currentUser?.role.canManageMasterData ?? false;
    final q = _search.trim().toLowerCase();

    final suppliers = ctrl.allSuppliers.where((s) {
      if (q.isNotEmpty) {
        return s.name.toLowerCase().contains(q) ||
            s.tradeName.toLowerCase().contains(q) ||
            s.city.toLowerCase().contains(q) ||
            s.contactPerson.toLowerCase().contains(q) ||
            s.phone.toLowerCase().contains(q);
      }
      return true;
    }).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Suppliers')),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AddSupplierScreen(),
                ),
              ),
              icon: const Icon(Icons.add_business_outlined),
              label: const Text('Add Supplier'),
            )
          : null,
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          TextField(
            onChanged: (v) => setState(() => _search = v),
            decoration: const InputDecoration(
              hintText: 'Search supplier, city, contact, or phone...',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              isDense: true,
            ),
          ),
          const SizedBox(height: 12),
          if (suppliers.isEmpty)
            const EmptyState(
              icon: Icons.business_outlined,
              title: 'No suppliers found',
              subtitle: 'Tap "Add Supplier" below to add your vendors.',
            )
          else
            for (int i = 0; i < suppliers.length; i++) ...[
              _SupplierCard(
                supplier: suppliers[i],
                canManage: canManage,
                onEdit: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        AddSupplierScreen(existingSupplier: suppliers[i]),
                  ),
                ),
                onDelete: () => _confirmDelete(context, suppliers[i]),
              ),
              if (i < suppliers.length - 1) const SizedBox(height: 10),
            ],
        ],
      ),
    );
  }
}

class _SupplierCard extends StatelessWidget {
  const _SupplierCard({
    required this.supplier,
    required this.canManage,
    required this.onEdit,
    required this.onDelete,
  });

  final Supplier supplier;
  final bool canManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: pal.primarySoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.business_outlined,
                    size: 18,
                    color: pal.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        supplier.name,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          color: pal.textPrimary,
                        ),
                      ),
                      if (supplier.tradeName.isNotEmpty &&
                          supplier.tradeName != supplier.name) ...[
                        const SizedBox(height: 2),
                        Text(
                          supplier.tradeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: pal.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (canManage)
                  PopupMenuButton<String>(
                    tooltip: 'Options',
                    padding: EdgeInsets.zero,
                    onSelected: (action) {
                      if (action == 'edit') onEdit();
                      if (action == 'delete') onDelete();
                    },
                    itemBuilder: (_) => [
                      const PopupMenuItem(
                        value: 'edit',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(Icons.edit_outlined),
                          title: Text('Edit Supplier'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.delete_outline_rounded,
                            color: pal.danger,
                          ),
                          title: Text(
                            'Delete',
                            style: TextStyle(color: pal.danger),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 14, color: pal.textMuted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    supplier.displaySubtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: pal.textSecondary),
                  ),
                ),
              ],
            ),
            if (supplier.phone.isNotEmpty || supplier.email.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  Icon(Icons.phone_outlined, size: 14, color: pal.textMuted),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      [
                        if (supplier.phone.isNotEmpty) supplier.phone,
                        if (supplier.email.isNotEmpty) supplier.email,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: pal.textSecondary),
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

class AddSupplierScreen extends StatefulWidget {
  const AddSupplierScreen({super.key, this.existingSupplier});

  final Supplier? existingSupplier;

  @override
  State<AddSupplierScreen> createState() => _AddSupplierScreenState();
}

class _AddSupplierScreenState extends State<AddSupplierScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _tradeNameCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool get _isEditing => widget.existingSupplier != null;

  @override
  void initState() {
    super.initState();
    final ex = widget.existingSupplier;
    if (ex != null) {
      _nameCtrl.text = ex.name;
      _tradeNameCtrl.text = ex.tradeName;
      _addressCtrl.text = ex.address;
      _cityCtrl.text = ex.city;
      _pinCtrl.text = ex.pincode;
      _contactCtrl.text = ex.contactPerson;
      _phoneCtrl.text = ex.phone;
      _emailCtrl.text = ex.email;
      _notesCtrl.text = ex.notes;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _tradeNameCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _pinCtrl.dispose();
    _contactCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final ex = widget.existingSupplier;

    final err = ex != null
        ? ctrl.updateSupplier(
            id: ex.id,
            name: _nameCtrl.text,
            tradeName: _tradeNameCtrl.text,
            address: _addressCtrl.text,
            city: _cityCtrl.text,
            pincode: _pinCtrl.text,
            contactPerson: _contactCtrl.text,
            phone: _phoneCtrl.text,
            email: _emailCtrl.text,
            notes: _notesCtrl.text,
          )
        : ctrl.addSupplier(
            name: _nameCtrl.text,
            tradeName: _tradeNameCtrl.text,
            address: _addressCtrl.text,
            city: _cityCtrl.text,
            pincode: _pinCtrl.text,
            contactPerson: _contactCtrl.text,
            phone: _phoneCtrl.text,
            email: _emailCtrl.text,
            notes: _notesCtrl.text,
          );

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: pal.danger),
      );
      return;
    }

    final created = ex == null
        ? ctrl.findSupplierByName(_nameCtrl.text)
        : null;
    Navigator.pop(context, created);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing
              ? 'Updated "${_nameCtrl.text.trim()}" & logged in Audit Trail.'
              : 'Added "${_nameCtrl.text.trim()}" & logged in Audit Trail.',
        ),
        backgroundColor: pal.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Supplier' : 'Add Supplier'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            FormSectionCard(
              title: 'Business Details',
              subtitle: 'Supplier identity shown in MRN and Raw Materials',
              icon: Icons.business_outlined,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Supplier Name *',
                    hintText: 'e.g., Gujarat Agro Chem',
                  ),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter supplier name'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _tradeNameCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Legal / Trade Name (optional)',
                    hintText: 'e.g., Gujarat Agro Chem Pvt. Ltd.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Address & Contact',
              icon: Icons.contact_phone_outlined,
              children: [
                TextFormField(
                  controller: _addressCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Street / Industrial Area Address',
                  ),
                ),
                const SizedBox(height: 12),
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: TextFormField(
                    controller: _cityCtrl,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'City'),
                  ),
                  second: TextFormField(
                    controller: _pinCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Pincode',
                      counterText: '',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _contactCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Contact Person',
                  ),
                ),
                const SizedBox(height: 12),
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Phone'),
                  ),
                  second: TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Notes (optional)',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: pal.surface,
          border: Border(top: BorderSide(color: pal.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _save,
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      _isEditing ? 'Update Supplier' : 'Save Supplier',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
