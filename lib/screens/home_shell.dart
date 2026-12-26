import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../core/utils/responsive.dart';
import '../state/sahib_controller.dart';
import '../widgets/update_dialog.dart';
import 'approvals_screen.dart';
import 'audit_log_screen.dart';
import 'bulk_screen.dart';
import 'dashboard_screen.dart';
import 'raw_material_screen.dart';
import 'settings_profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  bool _initializedTab = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctrl = SahibScope.of(context);
      if (ctrl.autoCheckUpdates) {
        checkAndShowUpdateDialog(context, silentWhenUpToDate: true);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedTab) {
      _index = SahibScope.of(context).defaultTabIndex;
      _initializedTab = true;
    }
  }

  void _navigateTo(int tabIndex) {
    setState(() => _index = tabIndex);
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final user = ctrl.currentUser!;
    final pal = context.palette;
    final pendingCount = ctrl.pendingApprovalCount;
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= Responsive.mediumBreakpoint;
    final extendRail = width >= Responsive.expandedBreakpoint;

    final titles = [
      'Sahib Stock',
      'Raw Materials',
      'Bulk Stock',
      'Approvals',
      'Audit Trail',
      'Profile & Settings',
    ];

    final pages = [
      DashboardScreen(onNavigateTab: _navigateTo),
      const RawMaterialScreen(),
      const BulkScreen(),
      const ApprovalsScreen(),
      const AuditLogScreen(),
      const SettingsProfileScreen(embedded: true),
    ];

    Widget buildAppBar() {
      return AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(titles[_index]),
            Text(
              '${user.name} · ${user.role.label}',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: pal.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: pal.isDark ? 'Light Mode' : 'Dark Mode',
            icon: Icon(
              pal.isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 21,
            ),
            onPressed: () => ctrl.setThemeMode(
              pal.isDark ? ThemeMode.light : ThemeMode.dark,
            ),
          ),
          if (!useRail)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SettingsProfileScreen(),
                  ),
                ),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: pal.primarySoft,
                  child: Text(
                    user.initials,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: pal.primary,
                    ),
                  ),
                ),
              ),
            )
          else
            const SizedBox(width: 8),
        ],
      );
    }

    final navItems = [
      (
        icon: Icons.grid_view_outlined,
        selectedIcon: Icons.grid_view_rounded,
        label: 'Home',
        badge: 0,
      ),
      (
        icon: Icons.science_outlined,
        selectedIcon: Icons.science_rounded,
        label: 'Raw Mat.',
        badge: 0,
      ),
      (
        icon: Icons.propane_tank_outlined,
        selectedIcon: Icons.propane_tank_rounded,
        label: 'Bulk',
        badge: 0,
      ),
      (
        icon: Icons.fact_check_outlined,
        selectedIcon: Icons.fact_check_rounded,
        label: 'Approvals',
        badge: pendingCount,
      ),
      (
        icon: Icons.history_outlined,
        selectedIcon: Icons.history_rounded,
        label: 'Audit',
        badge: 0,
      ),
    ];

    if (useRail) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: _index,
              extended: extendRail,
              minWidth: 74,
              minExtendedWidth: 214,
              onDestinationSelected: _navigateTo,
              leading: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: 16,
                  horizontal: extendRail ? 12 : 0,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: pal.primarySoft,
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.science_rounded,
                        size: 20,
                        color: pal.primary,
                      ),
                    ),
                    if (extendRail) ...[
                      const SizedBox(width: 10),
                      Text(
                        'Sahib Stock',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: pal.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              destinations: [
                ...navItems.map(
                  (item) => NavigationRailDestination(
                    icon: Badge(
                      isLabelVisible: item.badge > 0,
                      label: Text('${item.badge}'),
                      backgroundColor: pal.warning,
                      child: Icon(item.icon),
                    ),
                    selectedIcon: Badge(
                      isLabelVisible: item.badge > 0,
                      label: Text('${item.badge}'),
                      backgroundColor: pal.warning,
                      child: Icon(item.selectedIcon),
                    ),
                    label: Text(item.label),
                  ),
                ),
                const NavigationRailDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: Text('Settings'),
                ),
              ],
            ),
            VerticalDivider(width: 1, color: pal.border),
            Expanded(
              child: Scaffold(
                appBar: PreferredSize(
                  preferredSize: const Size.fromHeight(kToolbarHeight),
                  child: buildAppBar(),
                ),
                body: IndexedStack(
                  index: _index,
                  children: pages,
                ),
              ),
            ),
          ],
        ),
      );
    }

    // Compact phones: bottom navigation + avatar opening Settings & Profile
    final phoneIndex = _index >= 5 ? 0 : _index;
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: buildAppBar(),
      ),
      body: IndexedStack(
        index: phoneIndex,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: pal.surface,
          border: Border(top: BorderSide(color: pal.border)),
        ),
        child: NavigationBar(
          selectedIndex: phoneIndex,
          onDestinationSelected: _navigateTo,
          destinations: navItems
              .map(
                (item) => NavigationDestination(
                  icon: Badge(
                    isLabelVisible: item.badge > 0,
                    label: Text('${item.badge}'),
                    backgroundColor: pal.warning,
                    child: Icon(item.icon),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: item.badge > 0,
                    label: Text('${item.badge}'),
                    backgroundColor: pal.warning,
                    child: Icon(item.selectedIcon),
                  ),
                  label: item.label,
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}
