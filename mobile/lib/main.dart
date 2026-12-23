import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import 'data/api_client.dart';
import 'data/local_store.dart';
import 'data/race_repository.dart';
import 'domain/catalog.dart';
import 'ui/home_page.dart';

/// En el celular, `localhost` llega al PC por USB con `adb reverse`.
const _apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://localhost:8090',
);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // El navegador es solo una vista previa: usa el mismo SQL sobre WebAssembly
  // y la API en su mismo origen (ver `web-preview.conf`).
  final factory = kIsWeb ? databaseFactoryFfiWeb : databaseFactory;
  final folder = kIsWeb ? '' : await getDatabasesPath();
  final store = await LocalStore.open(factory, p.join(folder, 'f1.db'));
  final api = ApiClient(kIsWeb ? Uri.base : Uri.parse(_apiUrl));
  final repository = RaceRepository(store, api, [
    for (final track in tracks) track.id,
  ]);
  runApp(F1App(repository: repository));
}
