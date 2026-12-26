import 'package:material_ui/material_ui.dart';

import '../core/theme/sahib_theme.dart';
import '../state/sahib_controller.dart';
import '../widgets/update_dialog.dart';
import 'approvals_screen.dart';
import 'audit_log_screen.dart';
import 'bulk_screen.dart';
import 'dashboard_screen.dart';
import 'docs_screen.dart';
import 'raw_material_screen.dart';
import 'settings_profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;
  bool _initializedTab = false;
  DateTime? _lastResumeCheck;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _silentCheckForUpdates();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final now = DateTime.now();
      if (_lastResumeCheck == null ||
          now.difference(_lastResumeCheck!) > const Duration(seconds: 30)) {
        _silentCheckForUpdates();
      }
    }
  }

  void _silentCheckForUpdates() {
    if (!mounted) return;
    final ctrl = SahibScope.of(context);
    if (ctrl.autoCheckUpdates) {
      _lastResumeCheck = DateTime.now();
      checkAndShowUpdateDialog(context, silentWhenUpToDate: true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedTab) {
      _index = SahibScope.of(context).defaultTabIndex.clamp(0, 4);
      _initializedTab = true;
    }
  }

  void _navigateTo(int tabIndex) {
    setState(() => _index = tabIndex.clamp(0, 4));
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = SahibScope.of(context);
    final user = ctrl.currentUser!;
    final pal = context.palette;
    final pendingCount = ctrl.pendingApprovalCount;

    final titles = [
      'Sahib Stock',
      'Raw Materials',
      'Bulk Stock',
      'Stock Documents',
      'Audit Trail',
    ];

    final pages = [
      DashboardScreen(onNavigateTab: _navigateTo),
      const RawMaterialScreen(),
      const BulkScreen(),
      const DocsScreen(),
      const AuditLogScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              titles[_index],
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              '${user.name} · ${user.role.label}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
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
            tooltip: 'Approvals',
            icon: Badge(
              isLabelVisible: pendingCount > 0,
              label: Text('$pendingCount'),
              backgroundColor: pal.warning,
              child: const Icon(Icons.fact_check_outlined, size: 21),
            ),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const ApprovalsScreen(asPage: true),
              ),
            ),
          ),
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
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 2),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsProfileScreen(),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: CircleAvatar(
                  radius: 17,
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
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _index,
        children: pages,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: pal.surface,
          border: Border(top: BorderSide(color: pal.border)),
        ),
        child: SafeArea(
          top: false,
          child: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _navigateTo,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.grid_view_outlined),
                selectedIcon: Icon(Icons.grid_view_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.science_outlined),
                selectedIcon: Icon(Icons.science_rounded),
                label: 'Raw Mat.',
              ),
              NavigationDestination(
                icon: Icon(Icons.propane_tank_outlined),
                selectedIcon: Icon(Icons.propane_tank_rounded),
                label: 'Bulk',
              ),
              NavigationDestination(
                icon: Icon(Icons.description_outlined),
                selectedIcon: Icon(Icons.description_rounded),
                label: 'Docs',
              ),
              NavigationDestination(
                icon: Icon(Icons.history_outlined),
                selectedIcon: Icon(Icons.history_rounded),
                label: 'Audit',
              ),
            ],
          ),
        ),
      ),
    );
  }
}
