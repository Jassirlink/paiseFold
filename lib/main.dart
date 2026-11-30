import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'app/paisa_fold_app.dart';
import 'core/di/dependencies.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  String? version;
  try {
    final info = await PackageInfo.fromPlatform();
    version = '${info.version} (${info.buildNumber})';
  } on PlatformException {
    // Keep the local ledger usable if package metadata is unavailable.
  } on MissingPluginException {
    // Package metadata is provided by the host app.
  }
  runApp(PaisaFoldApp(services: configureDependencies(), version: version));
}
