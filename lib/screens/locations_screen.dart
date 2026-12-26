import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../models/app_models.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class LocationsScreen extends StatelessWidget {
  const LocationsScreen({super.key});

  void _confirmDelete(BuildContext context, StockLocation loc) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Material Centre?'),
        content: Text(
          'Remove "${loc.name}" (${loc.code})? Centres that still contain raw materials or bulk products cannot be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: pal.danger,
              foregroundColor: pal.isDark ? const Color(0xFF2B0B0E) : Colors.white,
            ),
            onPressed: () {
              final err = ctrl.deleteLocation(loc);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    err ?? 'Deleted "${loc.name}" & logged in Audit Trail.',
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
    final pal = context.palette;
    final canManage = ctrl.currentUser?.role.canManageMasterData ?? false;
    final locations = ctrl.allLocations;

    return Scaffold(
      appBar: AppBar(title: const Text('Material Centres')),
      floatingActionButton: canManage
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AddLocationScreen(),
                ),
              ),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add Centre'),
            )
          : null,
      body: locations.isEmpty
          ? const EmptyState(
              icon: Icons.location_off_outlined,
              title: 'No material centres',
              subtitle: 'Add a plant, godown, or bulk tank farm.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: locations.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final loc = locations[i];
                final rmCount = ctrl.rawMaterialCountInLocation(loc.id);
                final bkCount = ctrl.bulkCountInLocation(loc.id);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            StatusBadge(
                              label: loc.code,
                              backgroundColor: pal.primarySoft,
                              textColor: pal.primary,
                              icon: Icons.location_on_outlined,
                            ),
                            const Spacer(),
                            if (canManage)
                              PopupMenuButton<String>(
                                tooltip: 'Options',
                                onSelected: (action) {
                                  if (action == 'edit') {
                                    Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => AddLocationScreen(
                                          existingLocation: loc,
                                        ),
                                      ),
                                    );
                                  } else if (action == 'delete') {
                                    _confirmDelete(context, loc);
                                  }
                                },
                                itemBuilder: (_) => [
                                  const PopupMenuItem(
                                    value: 'edit',
                                    child: ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(Icons.edit_outlined),
                                      title: Text('Edit Centre'),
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
                          loc.name,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: pal.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${loc.type} · ${loc.city}',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: pal.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            StatusBadge(
                              label: '$rmCount Raw Materials',
                              backgroundColor: pal.rawMaterialSoft,
                              textColor: pal.rawMaterial,
                              icon: Icons.science_outlined,
                            ),
                            StatusBadge(
                              label: '$bkCount Bulk Tanks',
                              backgroundColor: pal.bulkSoft,
                              textColor: pal.bulk,
                              icon: Icons.propane_tank_outlined,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

class AddLocationScreen extends StatefulWidget {
  const AddLocationScreen({super.key, this.existingLocation});

  final StockLocation? existingLocation;

  @override
  State<AddLocationScreen> createState() => _AddLocationScreenState();
}

class _AddLocationScreenState extends State<AddLocationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _codeCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  String _type = 'Raw Material Warehouse';

  static const _types = [
    'Manufacturing Plant',
    'Raw Material Warehouse',
    'Bulk Storage & Blending',
    'Finished Goods Godown',
    'Distribution Centre',
  ];

  bool get _isEditing => widget.existingLocation != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingLocation;
    if (existing != null) {
      _nameCtrl.text = existing.name;
      _codeCtrl.text = existing.code;
      _cityCtrl.text = existing.city == '-' ? '' : existing.city;
      _type = _types.contains(existing.type) ? existing.type : _types.first;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _codeCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ctrl = SahibScope.of(context);
    final existing = widget.existingLocation;
    final err = existing != null
        ? ctrl.updateLocation(
            id: existing.id,
            name: _nameCtrl.text,
            code: _codeCtrl.text,
            type: _type,
            city: _cityCtrl.text,
          )
        : ctrl.addLocation(
            name: _nameCtrl.text,
            code: _codeCtrl.text,
            type: _type,
            city: _cityCtrl.text,
          );

    final pal = context.palette;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: pal.danger),
      );
      return;
    }
    Navigator.pop(context);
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
        title: Text(_isEditing ? 'Edit Material Centre' : 'Add Material Centre'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            FormSectionCard(
              title: 'Centre Details',
              subtitle: 'Plants, raw material godowns, or bulk tank farms',
              icon: Icons.location_city_outlined,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Centre / Godown Name *',
                    hintText: 'e.g., Amritsar Agro Depot',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Centre name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _codeCtrl,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Centre Code *',
                    hintText: 'e.g., ASR-04',
                  ),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Centre code is required'
                      : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _type,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Facility Type',
                  ),
                  items: _types
                      .map(
                        (t) => DropdownMenuItem(
                          value: t,
                          child: Text(t, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _type = v);
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _cityCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'City / State',
                    hintText: 'e.g., Amritsar, PB',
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
                    label: Text(_isEditing ? 'Save Changes' : 'Add Centre'),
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
