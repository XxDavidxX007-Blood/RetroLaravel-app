import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'core/api_client.dart';
import 'core/config.dart';
import 'core/token_storage.dart';
import 'services/admin_service.dart';
import 'services/auth_service.dart';
import 'services/cliente_service.dart';
import 'services/realtime_service.dart';
import 'state/auth_provider.dart';
import 'state/cart_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final config = AppConfig.instance;
  await config.load();

  final api = ApiClient(config);
  final realtime = RealtimeService(config);
  final auth = AuthProvider(
    api: api,
    authService: AuthService(api),
    realtime: realtime,
    storage: TokenStorage(),
  );

  runApp(
    MultiProvider(
      providers: [
        Provider.value(value: config),
        Provider.value(value: api),
        Provider.value(value: realtime),
        Provider(create: (_) => ClienteService(api)),
        Provider(create: (_) => AdminService(api)),
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider(create: (_) => CartProvider()),
      ],
      child: const RetroRestauranteApp(),
    ),
  );

  auth.iniciar();
}
