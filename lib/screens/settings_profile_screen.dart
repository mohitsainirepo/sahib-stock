import 'package:material_ui/material_ui.dart';

import '../core/services/app_updater_service.dart';
import '../core/theme/sahib_theme.dart';
import '../core/utils/responsive.dart';
import '../state/sahib_controller.dart';
import '../widgets/common_widgets.dart';
import '../widgets/update_dialog.dart';

class SettingsProfileScreen extends StatefulWidget {
  const SettingsProfileScreen({super.key, this.embedded = false});

  /// When true, renders without its own AppBar (inside HomeShell).
  final bool embedded;

  @override
  State<SettingsProfileScreen> createState() => _SettingsProfileScreenState();
}

class _SettingsProfileScreenState extends State<SettingsProfileScreen> {
  String _versionLabel = 'v1.0.0 (1)';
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
    final pad = Responsive.horizontalPadding(MediaQuery.sizeOf(context).width);
    final locations = ctrl.accessibleLocations;

    final body = ListView(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 32),
      children: [
        ResponsiveContainer(
          maxWidth: 780,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Profile Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 28,
                            backgroundColor: pal.primarySoft,
                            child: Text(
                              user.initials,
                              style: TextStyle(
                                fontSize: 19,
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
                                  style: TextStyle(
                                    fontSize: 17.5,
                                    fontWeight: FontWeight.w800,
                                    color: pal.textPrimary,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  user.email,
                                  style: TextStyle(
                                    fontSize: 13,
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
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _nameCtrl,
                                textCapitalization: TextCapitalization.words,
                                decoration: const InputDecoration(
                                  labelText: 'Display Name',
                                  isDense: true,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton(
                              onPressed: () =>
                                  setState(() => _editingName = false),
                              child: const Text('Cancel'),
                            ),
                            const SizedBox(width: 8),
                            FilledButton(
                              onPressed: () => _saveName(ctrl),
                              child: const Text('Save'),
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
                          fontSize: 12,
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
                          fontSize: 12,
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
              const SizedBox(height: 14),

              // Appearance & Theme Customisation
              FormSectionCard(
                title: 'Appearance & Theme',
                subtitle: 'Choose light, dark, accent color, and text size',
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
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          icon: Icon(Icons.brightness_auto_outlined, size: 17),
                          label: Text('System'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          icon: Icon(Icons.light_mode_outlined, size: 17),
                          label: Text('Light'),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          icon: Icon(Icons.dark_mode_outlined, size: 17),
                          label: Text('Dark'),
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
                            horizontal: 12,
                            vertical: 9,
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
                                width: 16,
                                height: 16,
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
                              const SizedBox(width: 8),
                              Text(
                                preset.label,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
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
                      segments: AppTextScale.values
                          .map(
                            (scale) => ButtonSegment(
                              value: scale,
                              label: Text(scale.label),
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
                subtitle: 'Tailor defaults for daily stock operations',
                icon: Icons.tune_rounded,
                children: [
                  ResponsiveFormRow(
                    first: DropdownButtonFormField<int>(
                      initialValue: ctrl.defaultTabIndex,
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
                    second: DropdownButtonFormField<String>(
                      initialValue: ctrl.defaultRawUnit,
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
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text(
                      'Highlight low stock alerts',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Show warning pills on items below minimum level',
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
                      'Notify staff automatically when a newer APK is published',
                      style: TextStyle(fontSize: 12, color: pal.textSecondary),
                    ),
                    value: ctrl.autoCheckUpdates,
                    onChanged: ctrl.setAutoCheckUpdates,
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Updates & Account
              FormSectionCard(
                title: 'App & Account',
                subtitle: 'Version info, updates, and session control',
                icon: Icons.info_outline_rounded,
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
                        Icons.system_update_rounded,
                        size: 20,
                        color: pal.primary,
                      ),
                    ),
                    title: const Text(
                      'Sahib Stock',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Installed version $_versionLabel',
                      style: TextStyle(fontSize: 12, color: pal.textSecondary),
                    ),
                    trailing: OutlinedButton(
                      onPressed: () => checkAndShowUpdateDialog(
                        context,
                        silentWhenUpToDate: false,
                      ),
                      child: const Text('Check Updates'),
                    ),
                  ),
                  const SizedBox(height: 8),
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
                                ),
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  if (!widget.embedded) {
                                    Navigator.of(context).popUntil((r) => r.isFirst);
                                  }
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
        ),
      ],
    );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(title: const Text('Profile & Settings')),
      body: body,
    );
  }
}
