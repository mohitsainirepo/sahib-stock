import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../models/app_models.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';

class UserManagementScreen extends StatelessWidget {
  const UserManagementScreen({super.key});

  void _confirmDelete(BuildContext context, AppUser target) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove User?'),
        content: Text(
          'Remove "${target.name}" (${target.email}, ${target.role.label})? They will no longer be able to sign in. Past audit logs remain preserved.',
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
              final err = ctrl.deleteUser(target);
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    err ?? 'Removed "${target.name}" & logged in Audit Trail.',
                  ),
                  backgroundColor: err != null ? pal.danger : pal.success,
                ),
              );
            },
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final currentUser = ctrl.currentUser;
    final isAdmin = currentUser?.role == UserRole.admin;
    final users = ctrl.allUsers;

    return Scaffold(
      appBar: AppBar(title: const Text('Users & Roles')),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AddUserScreen(),
                ),
              ),
              icon: const Icon(Icons.person_add_alt_1_outlined),
              label: const Text('Add User'),
            )
          : null,
      body: !isAdmin
          ? const EmptyState(
              icon: Icons.admin_panel_settings_outlined,
              title: 'Admin access required',
              subtitle: 'Only Admin accounts can add, update, or remove users.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: users.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (ctx, i) {
                final user = users[i];
                final isSelf = user.id == currentUser?.id;
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: pal.primarySoft,
                              child: Text(
                                user.initials,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: pal.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isSelf ? '${user.name} (You)' : user.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: pal.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    user.email,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: pal.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: 'Options',
                              onSelected: (action) {
                                if (action == 'edit') {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          AddUserScreen(existingUser: user),
                                    ),
                                  );
                                } else if (action == 'delete') {
                                  _confirmDelete(context, user);
                                }
                              },
                              itemBuilder: (_) => [
                                const PopupMenuItem(
                                  value: 'edit',
                                  child: ListTile(
                                    dense: true,
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(Icons.edit_outlined),
                                    title: Text('Edit User & Role'),
                                  ),
                                ),
                                if (!isSelf)
                                  PopupMenuItem(
                                    value: 'delete',
                                    child: ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      leading: Icon(
                                        Icons.person_remove_outlined,
                                        color: pal.danger,
                                      ),
                                      title: Text(
                                        'Remove User',
                                        style: TextStyle(color: pal.danger),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            StatusBadge(
                              label: user.role.label,
                              backgroundColor: user.role == UserRole.admin
                                  ? pal.primarySoft
                                  : pal.surfaceSubtle,
                              textColor: user.role == UserRole.admin
                                  ? pal.primary
                                  : pal.textPrimary,
                              icon: Icons.verified_user_outlined,
                            ),
                            ...user.assignedLocationIds.map(
                              (locId) => StatusBadge(
                                label: ctrl.locationName(locId),
                                backgroundColor: pal.surfaceSubtle,
                                textColor: pal.textSecondary,
                                icon: Icons.location_on_outlined,
                              ),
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

class AddUserScreen extends StatefulWidget {
  const AddUserScreen({super.key, this.existingUser});

  final AppUser? existingUser;

  @override
  State<AddUserScreen> createState() => _AddUserScreenState();
}

class _AddUserScreenState extends State<AddUserScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  UserRole _role = UserRole.storekeeper;
  Set<String> _selectedLocationIds = {};
  bool _obscurePassword = true;
  bool _initialized = false;

  bool get _isEditing => widget.existingUser != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      final ctrl = SahibScope.of(context);
      final existing = widget.existingUser;
      if (existing != null) {
        _nameCtrl.text = existing.name;
        _emailCtrl.text = existing.email;
        _role = existing.role;
        _selectedLocationIds = existing.assignedLocationIds.toSet();
      } else {
        _selectedLocationIds = ctrl.allLocations.map((l) => l.id).toSet();
      }
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ctrl = SahibScope.of(context);
    final existing = widget.existingUser;

    final err = existing != null
        ? ctrl.updateUser(
            id: existing.id,
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            newPassword: _passwordCtrl.text.trim().isEmpty
                ? null
                : _passwordCtrl.text.trim(),
            role: _role,
            assignedLocationIds: _selectedLocationIds.toList(),
          )
        : ctrl.addUser(
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passwordCtrl.text.trim(),
            role: _role,
            assignedLocationIds: _selectedLocationIds.toList(),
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
    final ctrl = SahibScope.of(context);
    final pal = context.palette;
    final locations = ctrl.allLocations;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit User & Role' : 'Add User'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            FormSectionCard(
              title: 'Account Details',
              subtitle: 'Staff member login credentials',
              icon: Icons.person_outline_rounded,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Full Name *',
                    hintText: 'e.g., Amanpreet Gill',
                  ),
                  validator: (v) => (v == null || v.trim().length < 2)
                      ? 'Enter full name'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Email Address *',
                    hintText: 'e.g., aman@sahib.com',
                  ),
                  validator: (v) {
                    if (v == null || !v.contains('@')) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  decoration: InputDecoration(
                    labelText: _isEditing
                        ? 'New Password (optional)'
                        : 'Password (min 6 chars) *',
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                    ),
                  ),
                  validator: (v) {
                    final text = (v ?? '').trim();
                    if (_isEditing && text.isEmpty) return null;
                    if (text.length < 6) return 'Minimum 6 characters';
                    return null;
                  },
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Role & Permissions',
              subtitle: _role.description,
              icon: Icons.admin_panel_settings_outlined,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: UserRole.values.map((role) {
                    return ChoiceChip(
                      label: Text(role.label),
                      showCheckmark: false,
                      selected: _role == role,
                      onSelected: (_) => setState(() => _role = role),
                    );
                  }).toList(),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Assigned Material Centres',
              subtitle: _role.canViewAllLocations
                  ? '${_role.label} can view all centres automatically'
                  : 'Select which centres this staff member can access',
              icon: Icons.location_on_outlined,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: locations.map((loc) {
                    final selected = _selectedLocationIds.contains(loc.id);
                    return FilterChip(
                      label: Text(loc.name),
                      selected: selected,
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            _selectedLocationIds.add(loc.id);
                          } else {
                            _selectedLocationIds.remove(loc.id);
                          }
                        });
                      },
                    );
                  }).toList(),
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
                    label: Text(_isEditing ? 'Save User' : 'Create User'),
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
