import 'package:material_ui/material_ui.dart';

import 'core/theme/sahib_theme.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/sahib_controller.dart';

class SahibApp extends StatefulWidget {
  const SahibApp({super.key});

  @override
  State<SahibApp> createState() => _SahibAppState();
}

class _SahibAppState extends State<SahibApp> {
  final SahibController _controller = SahibController();

  @override
  void initState() {
    super.initState();
    _controller.loadPreferences();
    _controller.restoreSession();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SahibScope(
      controller: _controller,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return MaterialApp(
            title: 'Sahib Stock',
            debugShowCheckedModeBanner: false,
            themeMode: _controller.themeMode,
            theme: SahibTheme.buildLight(_controller.accentPreset),
            darkTheme: SahibTheme.buildDark(_controller.accentPreset),
            builder: (context, child) {
              final media = MediaQuery.of(context);
              return MediaQuery(
                data: media.copyWith(
                  textScaler: TextScaler.linear(_controller.textScale.factor),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: _controller.isRestoringSession
                ? const _SessionRestoreSplash()
                : _controller.isAuthenticated
                    ? const HomeShell()
                    : const LoginScreen(),
          );
        },
      ),
    );
  }
}

class _SessionRestoreSplash extends StatelessWidget {
  const _SessionRestoreSplash();

  @override
  Widget build(BuildContext context) {
    final pal = context.palette;
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: pal.primarySoft,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Icon(
                Icons.science_rounded,
                size: 30,
                color: pal.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Sahib Stock',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: pal.textPrimary,
              ),
            ),
            const SizedBox(height: 18),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
