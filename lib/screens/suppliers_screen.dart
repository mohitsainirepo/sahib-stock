import 'package:material_ui/material_ui.dart';

import '../core/services/gst_lookup_service.dart';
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
  int _filter = 0; // 0: All, 1: GST Registered, 2: Unregistered

  void _confirmDelete(BuildContext context, Supplier sup) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Supplier?'),
        content: Text(
          'Remove "${sup.name}"${sup.hasGstin ? ' (${sup.gstin})' : ''} from the supplier master? Historical MRNs will keep their recorded supplier name.',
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
      if (_filter == 1 && !s.hasGstin) return false;
      if (_filter == 2 && s.hasGstin) return false;
      if (q.isNotEmpty) {
        return s.name.toLowerCase().contains(q) ||
            s.tradeName.toLowerCase().contains(q) ||
            s.gstin.toLowerCase().contains(q) ||
            s.city.toLowerCase().contains(q) ||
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
              hintText: 'Search supplier, GSTIN, city, or phone...',
              prefixIcon: Icon(Icons.search_rounded, size: 20),
              isDense: true,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ChoiceChip(
                  label: Text('All (${ctrl.allSuppliers.length})'),
                  showCheckmark: false,
                  selected: _filter == 0,
                  onSelected: (_) => setState(() => _filter = 0),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: const Text('GST Registered'),
                  showCheckmark: false,
                  selected: _filter == 1,
                  onSelected: (_) => setState(() => _filter = 1),
                ),
                const SizedBox(width: 6),
                ChoiceChip(
                  label: const Text('Unregistered'),
                  showCheckmark: false,
                  selected: _filter == 2,
                  onSelected: (_) => setState(() => _filter = 2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (suppliers.isEmpty)
            const EmptyState(
              icon: Icons.business_outlined,
              title: 'No suppliers found',
              subtitle:
                  'Add a supplier manually or fetch details using their 15-digit GSTIN.',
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
                StatusBadge(
                  label: supplier.hasGstin ? 'GST Registered' : 'Unregistered',
                  backgroundColor:
                      supplier.hasGstin ? pal.successSoft : pal.surfaceSubtle,
                  textColor:
                      supplier.hasGstin ? pal.success : pal.textSecondary,
                  icon: supplier.hasGstin
                      ? Icons.verified_outlined
                      : Icons.storefront_outlined,
                ),
                if (supplier.stateName.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      supplier.stateName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: pal.textMuted,
                      ),
                    ),
                  ),
                ] else
                  const Spacer(),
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
            const SizedBox(height: 8),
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
                style: TextStyle(fontSize: 12, color: pal.textSecondary),
              ),
            ],
            if (supplier.hasGstin) ...[
              const SizedBox(height: 7),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: pal.surfaceSubtle,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: pal.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'GSTIN: ',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: pal.textMuted,
                      ),
                    ),
                    Flexible(
                      child: Text(
                        supplier.gstin,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                          color: pal.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 8),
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
  final _gstinCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _tradeNameCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  bool _gstMode = true; // true = Fetch by GST, false = Manual Entry
  bool _fetching = false;
  bool _gstVerified = false;
  String _stateCode = '';
  String? _fetchMessage;
  bool _fetchError = false;
  String? _entityType;

  bool get _isEditing => widget.existingSupplier != null;

  @override
  void initState() {
    super.initState();
    final ex = widget.existingSupplier;
    if (ex != null) {
      _gstMode = ex.hasGstin;
      _gstinCtrl.text = ex.gstin;
      _nameCtrl.text = ex.name;
      _tradeNameCtrl.text = ex.tradeName;
      _panCtrl.text = ex.pan;
      _stateCode = ex.stateCode;
      _stateCtrl.text = ex.stateName;
      _addressCtrl.text = ex.address;
      _cityCtrl.text = ex.city;
      _pinCtrl.text = ex.pincode;
      _contactCtrl.text = ex.contactPerson;
      _phoneCtrl.text = ex.phone;
      _emailCtrl.text = ex.email;
      _notesCtrl.text = ex.notes;
      _gstVerified = ex.isGstVerified;
    }
  }

  @override
  void dispose() {
    _gstinCtrl.dispose();
    _nameCtrl.dispose();
    _tradeNameCtrl.dispose();
    _panCtrl.dispose();
    _stateCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _pinCtrl.dispose();
    _contactCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchByGst() async {
    final ctrl = SahibScope.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _fetching = true;
      _fetchMessage = null;
      _fetchError = false;
    });

    final result = await GstLookupService.fetchByGstin(
      _gstinCtrl.text,
      apiUrlTemplate: ctrl.gstApiUrl,
      apiKey: ctrl.gstApiKey,
    );
    if (!mounted) return;

    setState(() {
      _fetching = false;
      _gstinCtrl.text = result.gstin;
      _fetchMessage = result.message;
      _fetchError = !result.success;
      if (result.success) {
        _gstVerified = true;
        _panCtrl.text = result.pan;
        _stateCode = result.stateCode;
        _stateCtrl.text = result.stateName;
        _entityType = result.entityType;
        if (result.legalName.isNotEmpty) _nameCtrl.text = result.legalName;
        if (result.tradeName.isNotEmpty) {
          _tradeNameCtrl.text = result.tradeName;
        }
        if (result.address.isNotEmpty) _addressCtrl.text = result.address;
        if (result.city.isNotEmpty) _cityCtrl.text = result.city;
        if (result.pincode.isNotEmpty) _pinCtrl.text = result.pincode;
      } else if (result.pan.isNotEmpty) {
        _panCtrl.text = result.pan;
        _stateCode = result.stateCode;
        _stateCtrl.text = result.stateName;
        _entityType = result.entityType;
      }
    });
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final ex = widget.existingSupplier;
    final gstin = _gstinCtrl.text.trim();

    final err = ex != null
        ? ctrl.updateSupplier(
            id: ex.id,
            name: _nameCtrl.text,
            tradeName: _tradeNameCtrl.text,
            gstin: gstin,
            pan: _panCtrl.text,
            stateCode: _stateCode,
            stateName: _stateCtrl.text,
            address: _addressCtrl.text,
            city: _cityCtrl.text,
            pincode: _pinCtrl.text,
            contactPerson: _contactCtrl.text,
            phone: _phoneCtrl.text,
            email: _emailCtrl.text,
            notes: _notesCtrl.text,
            isGstVerified: gstin.isEmpty ? false : _gstVerified,
          )
        : ctrl.addSupplier(
            name: _nameCtrl.text,
            tradeName: _tradeNameCtrl.text,
            gstin: gstin,
            pan: _panCtrl.text,
            stateCode: _stateCode,
            stateName: _stateCtrl.text,
            address: _addressCtrl.text,
            city: _cityCtrl.text,
            pincode: _pinCtrl.text,
            contactPerson: _contactCtrl.text,
            phone: _phoneCtrl.text,
            email: _emailCtrl.text,
            notes: _notesCtrl.text,
            isGstVerified: gstin.isNotEmpty && _gstVerified,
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
    final ctrl = SahibScope.of(context);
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
            if (!_isEditing) ...[
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: true,
                      icon: Icon(Icons.qr_code_scanner_rounded, size: 16),
                      label: Text('Fetch by GST', maxLines: 1),
                    ),
                    ButtonSegment(
                      value: false,
                      icon: Icon(Icons.edit_note_rounded, size: 16),
                      label: Text('Manual Add', maxLines: 1),
                    ),
                  ],
                  selected: {_gstMode},
                  onSelectionChanged: (s) => setState(() => _gstMode = s.first),
                ),
              ),
              const SizedBox(height: 14),
            ],
            if (_gstMode || _isEditing) ...[
              FormSectionCard(
                title: 'GSTIN Lookup',
                subtitle: ctrl.hasGstApiConfigured
                    ? 'Live GST API configured — enter 15-char GSTIN to auto-fill'
                    : 'Validates checksum & decodes State/PAN. Add a GST API URL in Settings for live portal fetch.',
                icon: Icons.verified_outlined,
                accentColor: pal.success,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _gstinCtrl,
                          textCapitalization: TextCapitalization.characters,
                          maxLength: 15,
                          decoration: const InputDecoration(
                            labelText: 'GSTIN (15 characters)',
                            hintText: 'e.g. 24AABCG1234A1Z6',
                            counterText: '',
                          ),
                          onChanged: (_) {
                            if (_gstVerified) {
                              setState(() => _gstVerified = false);
                            }
                          },
                          validator: (v) => GstLookupService.validateGstin(
                            v ?? '',
                            allowEmpty: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: FilledButton.icon(
                          onPressed: _fetching ? null : _fetchByGst,
                          style: FilledButton.styleFrom(
                            backgroundColor: pal.success,
                            foregroundColor: pal.isDark
                                ? const Color(0xFF042615)
                                : Colors.white,
                            minimumSize: const Size(0, 50),
                            padding:
                                const EdgeInsets.symmetric(horizontal: 14),
                          ),
                          icon: _fetching
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.search_rounded, size: 18),
                          label: const Text('Fetch'),
                        ),
                      ),
                    ],
                  ),
                  if (_fetchMessage != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _fetchError ? pal.dangerSoft : pal.successSoft,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _fetchError ? pal.danger : pal.success,
                          width: 0.8,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            _fetchError
                                ? Icons.error_outline_rounded
                                : Icons.check_circle_outline_rounded,
                            size: 16,
                            color: _fetchError ? pal.danger : pal.success,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _fetchMessage!,
                              style: TextStyle(
                                fontSize: 12,
                                color: pal.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_entityType != null) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusBadge(
                          label: 'Entity: $_entityType',
                          backgroundColor: pal.primarySoft,
                          textColor: pal.primary,
                        ),
                        if (_stateCtrl.text.isNotEmpty)
                          StatusBadge(
                            label: '$_stateCode · ${_stateCtrl.text}',
                            backgroundColor: pal.surfaceSubtle,
                            textColor: pal.textPrimary,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
            ],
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
                    labelText: 'Supplier / Legal Name *',
                    hintText: 'e.g., Gujarat Agro Chem Pvt. Ltd.',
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
                    labelText: 'Trade / Short Name (optional)',
                    hintText: 'e.g., Gujarat Agro Chem',
                  ),
                ),
                const SizedBox(height: 12),
                ResponsiveFormRow(
                  breakpoint: 360,
                  first: TextFormField(
                    controller: _panCtrl,
                    textCapitalization: TextCapitalization.characters,
                    textInputAction: TextInputAction.next,
                    maxLength: 10,
                    decoration: const InputDecoration(
                      labelText: 'PAN',
                      counterText: '',
                    ),
                  ),
                  second: TextFormField(
                    controller: _stateCtrl,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(labelText: 'State'),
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
