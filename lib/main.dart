import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'sfx.dart';
import 'store.dart';
import 'ui/art.dart';
import 'ui/home.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [('Baloo Da 2', 'BalooDa2'), ('Galada', 'Galada')]) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/fonts/OFL-$file.txt'));
    }
  });
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Store.it.load();
  runApp(const RickshawApp());
  Sfx.init();
}

class RickshawApp extends StatelessWidget {
  const RickshawApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Rickshaw Rush',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'Baloo',
      colorScheme: ColorScheme.fromSeed(seedColor: magenta),
    ),
    home: const HomeScreen(),
  );
}
