import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'screens/shell/app_shell.dart';
import 'services/api_client.dart';
import 'services/key_value_store.dart';
import 'services/store_repository.dart';
import 'state/installed_items_controller.dart';
import 'state/store_controller.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final KeyValueStore keyValueStore =
      await SharedPreferencesKeyValueStore.persistent();
  final InstalledItemsController installed =
      InstalledItemsController(keyValueStore);
  await installed.load();

  final StoreRepository repository = ResilientStoreRepository(
    RemoteStoreRepository(ApiClient()),
  );

  runApp(OpenStoreApp(repository: repository, installed: installed));
}

/// Root widget. Dependencies are injected so tests can substitute the mock
/// repository and an in-memory installed-items registry.
class OpenStoreApp extends StatelessWidget {
  const OpenStoreApp({
    super.key,
    required this.repository,
    required this.installed,
  });

  final StoreRepository repository;
  final InstalledItemsController installed;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<StoreController>(
          create: (_) => StoreController(repository),
        ),
        ChangeNotifierProvider<InstalledItemsController>.value(
          value: installed,
        ),
      ],
      child: MaterialApp(
        title: AppTheme.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.system,
        home: const AppShell(),
      ),
    );
  }
}
