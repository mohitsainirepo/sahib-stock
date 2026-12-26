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
            home: _controller.isAuthenticated
                ? const HomeShell()
                : const LoginScreen(),
          );
        },
      ),
    );
  }
}
