import 'package:material_ui/material_ui.dart';

import '../core/services/app_updater_service.dart';
import '../core/theme/sahib_theme.dart';
import '../models/enums.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/update_dialog.dart';
import 'locations_screen.dart';
import 'number_series_screen.dart';
import 'suppliers_screen.dart';
import 'user_management_screen.dart';

class SettingsProfileScreen extends StatefulWidget {
  const SettingsProfileScreen({super.key});

  @override
  State<SettingsProfileScreen> createState() => _SettingsProfileScreenState();
}

class _SettingsProfileScreenState extends State<SettingsProfileScreen> {
  String _versionLabel = 'v1.2.0 (3)';
  bool _editingName = false;
  final _nameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    AppUpdaterService.getInstalledVersion().then((info) {
      if (mounted) {
        setState(() => _versionLabel = info.displayLabel);
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  void _startEditName(String currentName) {
    _nameCtrl.text = currentName;
    setState(() => _editingName = true);
  }

  void _saveName(SahibController ctrl) {
    final err = ctrl.updateProfileName(_nameCtrl.text);
    final pal = context.palette;
    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: pal.danger),
      );
      return;
    }
    setState(() => _editingName = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Profile name updated & logged in Audit Trail.'),
        backgroundColor: pal.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final user = ctrl.currentUser!;
    final pal = context.palette;
    final locations = ctrl.accessibleLocations;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: ListView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
        children: [
          // Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: pal.primarySoft,
                        child: Text(
                          user.initials,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: pal.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                                color: pal.textPrimary,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              user.email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: pal.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            StatusBadge(
                              label: user.role.label,
                              backgroundColor: pal.primarySoft,
                              textColor: pal.primary,
                              icon: Icons.verified_user_outlined,
                            ),
                          ],
                        ),
                      ),
                      if (!_editingName)
                        IconButton(
                          tooltip: 'Edit Name',
                          onPressed: () => _startEditName(user.name),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                    ],
                  ),
                  if (_editingName) ...[
                    const SizedBox(height: 14),
                    TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Display Name',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () =>
                                setState(() => _editingName = false),
                            child: const Text('Cancel'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => _saveName(ctrl),
                            child: const Text('Save Name'),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Divider(),
                  const SizedBox(height: 12),
                  Text(
                    'Role Permissions',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: pal.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user.role.description,
                    style: TextStyle(
                      fontSize: 13,
                      color: pal.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Accessible Locations',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: pal.textMuted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: locations
                        .map(
                          (l) => StatusBadge(
                            label: l.name,
                            backgroundColor: pal.surfaceSubtle,
                            textColor: pal.textPrimary,
                            icon: Icons.location_on_outlined,
                          ),
                        )
                        .toList(),
                  ),
                ],
              ),
            ),
          ),
          if (user.role.canManageMasterData) ...[
            const SizedBox(height: 14),
            FormSectionCard(
              title: 'Administration',
              subtitle: 'Manage material centres, staff accounts, and roles',
              icon: Icons.admin_panel_settings_outlined,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: pal.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.location_city_outlined,
                      size: 20,
                      color: pal.primary,
                    ),
                  ),
                  title: const Text(
                    'Material Centres',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${ctrl.allLocations.length} centres · Add, edit, or delete',
                    style: TextStyle(fontSize: 12, color: pal.textSecondary),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const LocationsScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: pal.successSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.business_outlined,
                      size: 20,
                      color: pal.success,
                    ),
                  ),
                  title: const Text(
                    'Suppliers',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${ctrl.allSuppliers.length} suppliers · Add, edit, or delete',
                    style: TextStyle(fontSize: 12, color: pal.textSecondary),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SuppliersScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: pal.warningSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.tag_rounded,
                      size: 20,
                      color: pal.warning,
                    ),
                  ),
                  title: const Text(
                    'Number Series',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Auto/Manual SKU, batch, MRN, transfer & issue series',
                    style: TextStyle(fontSize: 12, color: pal.textSecondary),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const NumberSeriesScreen(),
                    ),
                  ),
                ),
                if (user.role == UserRole.admin) ...[
                  const Divider(),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: pal.bulkSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.manage_accounts_outlined,
                        size: 20,
                        color: pal.bulk,
                      ),
                    ),
                    title: const Text(
                      'Users & Roles',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      '${ctrl.allUsers.length} users · Add, update role, or remove',
                      style: TextStyle(fontSize: 12, color: pal.textSecondary),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const UserManagementScreen(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 14),

          // Appearance & Theme Customisation
          FormSectionCard(
            title: 'Appearance & Theme',
            subtitle: 'Light, dark, accent color, and text size',
            icon: Icons.palette_outlined,
            children: [
              Text(
                'Theme Mode',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: pal.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(Icons.brightness_auto_outlined, size: 16),
                      label: Text('System', maxLines: 1),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(Icons.light_mode_outlined, size: 16),
                      label: Text('Light', maxLines: 1),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(Icons.dark_mode_outlined, size: 16),
                      label: Text('Dark', maxLines: 1),
                    ),
                  ],
                  selected: {ctrl.themeMode},
                  onSelectionChanged: (s) => ctrl.setThemeMode(s.first),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Accent Color',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: pal.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AccentPreset.values.map((preset) {
                  final selected = ctrl.accentPreset == preset;
                  final swatch =
                      pal.isDark ? preset.darkPrimary : preset.lightPrimary;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => ctrl.setAccentPreset(preset),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? swatch.withValues(alpha: pal.isDark ? 0.22 : 0.12)
                            : pal.surfaceSubtle,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected ? swatch : pal.border,
                          width: selected ? 1.6 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 15,
                            height: 15,
                            decoration: BoxDecoration(
                              color: swatch,
                              shape: BoxShape.circle,
                            ),
                            child: selected
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 11,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 7),
                          Text(
                            preset.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight:
                                  selected ? FontWeight.w700 : FontWeight.w500,
                              color: pal.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Text(
                'Text Visibility / Size',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: pal.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<AppTextScale>(
                  showSelectedIcon: false,
                  segments: AppTextScale.values
                      .map(
                        (scale) => ButtonSegment(
                          value: scale,
                          label: Text(scale.label, maxLines: 1),
                        ),
                      )
                      .toList(),
                  selected: {ctrl.textScale},
                  onSelectionChanged: (s) => ctrl.setTextScale(s.first),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Workspace Customisation
          FormSectionCard(
            title: 'Workspace Customisation',
            subtitle: 'Defaults for daily stock operations',
            icon: Icons.tune_rounded,
            children: [
              DropdownButtonFormField<int>(
                initialValue: ctrl.defaultTabIndex,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Default Startup Tab',
                ),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('Home Dashboard')),
                  DropdownMenuItem(value: 1, child: Text('Raw Material')),
                  DropdownMenuItem(value: 2, child: Text('Bulk Stock')),
                ],
                onChanged: (v) {
                  if (v != null) ctrl.setDefaultTabIndex(v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: ctrl.defaultRawUnit,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Default Raw Material Unit',
                ),
                items: const [
                  DropdownMenuItem(value: 'kg', child: Text('kg')),
                  DropdownMenuItem(value: 'L', child: Text('L')),
                  DropdownMenuItem(value: 'MT', child: Text('MT')),
                  DropdownMenuItem(value: 'pcs', child: Text('pcs')),
                ],
                onChanged: (v) {
                  if (v != null) ctrl.setDefaultRawUnit(v);
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Highlight low stock alerts',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Show warning badges below minimum level',
                  style: TextStyle(fontSize: 12, color: pal.textSecondary),
                ),
                value: ctrl.showLowStockBadges,
                onChanged: ctrl.setShowLowStockBadges,
              ),
              const Divider(),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Auto-check updates on launch',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  'Prompt when a newer APK is published',
                  style: TextStyle(fontSize: 12, color: pal.textSecondary),
                ),
                value: ctrl.autoCheckUpdates,
                onChanged: ctrl.setAutoCheckUpdates,
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Cloud Database (Firebase)
          FormSectionCard(
            title: 'Cloud Database (Firebase)',
            subtitle: ctrl.isCloudSignedIn
                ? 'Live sync active with ${ctrl.cloudDatabaseId}'
                : ctrl.isFirebaseReady
                    ? 'Connected to ${ctrl.cloudProjectId} (Demo session active)'
                    : 'Running in offline demo mode',
            icon: Icons.cloud_done_outlined,
            accentColor: ctrl.isCloudSignedIn ? pal.success : pal.primary,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StatusBadge(
                    label: ctrl.isCloudSignedIn
                        ? 'Live Sync'
                        : ctrl.isFirebaseReady
                            ? 'Firebase Ready'
                            : 'Demo Mode',
                    backgroundColor: ctrl.isCloudSignedIn
                        ? pal.successSoft
                        : pal.primarySoft,
                    textColor:
                        ctrl.isCloudSignedIn ? pal.success : pal.primary,
                    icon: ctrl.isCloudSignedIn
                        ? Icons.cloud_done_outlined
                        : Icons.cloud_outlined,
                  ),
                  StatusBadge(
                    label: ctrl.cloudProjectId,
                    backgroundColor: pal.surfaceSubtle,
                    textColor: pal.textPrimary,
                  ),
                  StatusBadge(
                    label: ctrl.cloudDatabaseId,
                    backgroundColor: pal.surfaceSubtle,
                    textColor: pal.textPrimary,
                  ),
                ],
              ),
              if (ctrl.lastSyncedAt != null || ctrl.isRealtimeActive) ...[
                const SizedBox(height: 8),
                Text(
                  ctrl.isRealtimeActive
                      ? 'Region: ${ctrl.cloudRegion} · Real-time updates active'
                      : 'Region: ${ctrl.cloudRegion} · Synced just now',
                  style: TextStyle(fontSize: 11.5, color: pal.textMuted),
                ),
              ],
              if (ctrl.cloudLastError != null && ctrl.isCloudSignedIn) ...[
                const SizedBox(height: 8),
                Text(
                  'Sync note: ${ctrl.cloudLastError}',
                  style: TextStyle(fontSize: 11.5, color: pal.warning),
                ),
              ],
              if (ctrl.isCloudSignedIn) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final err = await ctrl.syncFromCloud();
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                err ?? 'Synced latest data from ${ctrl.cloudDatabaseId}.',
                              ),
                              backgroundColor:
                                  err != null ? pal.danger : pal.success,
                            ),
                          );
                        },
                        icon: const Icon(Icons.sync_rounded, size: 17),
                        label: const Text('Sync Now'),
                      ),
                    ),
                    if (user.role == UserRole.admin) ...[
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.tonalIcon(
                          onPressed: () async {
                            final err = await ctrl.seedCloudMasterData();
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  err ??
                                      'Uploaded initial centres, suppliers, stock & series to Firestore.',
                                ),
                                backgroundColor:
                                    err != null ? pal.danger : pal.success,
                              ),
                            );
                          },
                          icon: const Icon(Icons.upload_outlined, size: 17),
                          label: const Text('Seed Data'),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),

          // App & Account
          FormSectionCard(
            title: 'App & Account',
            subtitle: 'Version info, updates, and sign out',
            icon: Icons.info_outline_rounded,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: pal.primarySoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.system_update_rounded,
                      size: 20,
                      color: pal.primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sahib Stock',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: pal.textPrimary,
                          ),
                        ),
                        Text(
                          'Installed version $_versionLabel',
                          style: TextStyle(
                            fontSize: 12,
                            color: pal.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () => checkAndShowUpdateDialog(
                    context,
                    silentWhenUpToDate: false,
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Check for Updates'),
                ),
              ),
              const SizedBox(height: 12),
              const Divider(),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: pal.danger,
                    side: BorderSide(color: pal.danger.withValues(alpha: 0.45)),
                  ),
                  onPressed: () {
                    showDialog<void>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Sign out?'),
                        content: Text(
                          'Signed in as ${user.name} (${user.role.label}). Your sign-out will be recorded in the audit log.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: pal.danger,
                              foregroundColor: pal.isDark
                                  ? const Color(0xFF2B0B0E)
                                  : Colors.white,
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              Navigator.of(context).popUntil((r) => r.isFirst);
                              ctrl.signOut();
                            },
                            child: const Text('Sign Out'),
                          ),
                        ],
                      ),
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Sign Out'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
