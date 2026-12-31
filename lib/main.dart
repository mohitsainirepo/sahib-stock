import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'core/services/firebase_sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FirebaseSyncService.instance.initialize();
  runApp(const SahibApp());
}
