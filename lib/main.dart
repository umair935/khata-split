import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/data/khata_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = KhataStore(SharedPrefsStorage());
  await store.load();
  runApp(KhataApp(store: store));
}
