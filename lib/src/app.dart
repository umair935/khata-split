import 'package:material_ui/material_ui.dart';

import 'data/khata_store.dart';
import 'screens/groups_screen.dart';

class KhataApp extends StatelessWidget {
  const KhataApp({super.key, required this.store});

  final KhataStore store;

  static const _seed = Color(0xFF1B7F5B);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Khata Split',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seed),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: _seed, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      home: GroupsScreen(store: store),
    );
  }
}
