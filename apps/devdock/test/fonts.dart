import 'dart:io';

import 'package:flutter/services.dart';
import 'package:package_config/package_config.dart';

/// Tests use placeholder boxes for text unless the real fonts are loaded.
Future<void> loadAppFonts() async {
  final config = (await findPackageConfig(Directory.current, recurse: true))!;
  String asset(String package, String path) =>
      config[package]!.root.resolve(path).toFilePath();
  Future<void> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    for (final path in paths) {
      loader.addFont(File(path).readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }

  const weights = ['Regular', 'Medium', 'SemiBold', 'Bold'];
  await load('Geist', [for (final w in weights) 'assets/fonts/Geist-$w.ttf']);
  await load('Geist Mono', [
    for (final w in weights) 'assets/fonts/GeistMono-$w.ttf',
  ]);
  await load('packages/lucide_icons_flutter/Lucide', [
    asset('lucide_icons_flutter', 'assets/lucide.ttf'),
  ]);
  final cache = Platform.environment['FLUTTER_ROOT'];
  await load('MaterialIcons', [
    '$cache/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
  ]);
}
