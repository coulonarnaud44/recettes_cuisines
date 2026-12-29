import 'dart:io';

import 'package:flutter/services.dart';

/// Charge les vraies polices pour les tests d'interface.
///
/// La police par défaut des tests dessine chaque lettre comme un carré plein,
/// environ deux fois plus large qu'une vraie police : une rangée qui tient sur
/// un téléphone déborde alors en test, et le test échoue sur un défaut qui
/// n'existe pas. La Roboto est fournie avec le SDK Flutter ; on la retrouve à
/// partir de FLUTTER_ROOT, ou en remontant depuis l'exécutable de test.
///
/// Example:
/// ```dart
/// setUpAll(chargerPolices);
/// ```
Future<void> chargerPolices() async {
  final dossier = _dossierPolices();
  if (dossier == null) return;

  final roboto = FontLoader('Roboto');
  var trouvee = false;
  for (final nom in const ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf']) {
    final fichier = File('${dossier.path}/$nom');
    if (fichier.existsSync()) {
      roboto.addFont(Future.value(ByteData.sublistView(fichier.readAsBytesSync())));
      trouvee = true;
    }
  }
  if (trouvee) await roboto.load();

  Future<ByteData> lire(String chemin) async =>
      ByteData.sublistView(File(chemin).readAsBytesSync());
  final icones = Directory(dossier.path)
      .listSync()
      .map((f) => f.path)
      .firstWhere((c) => c.toLowerCase().endsWith('materialicons-regular.otf'));
  await (FontLoader('MaterialIcons')..addFont(lire(icones))).load();
  await (FontLoader('Caveat')..addFont(lire('assets/polices/Caveat.ttf'))).load();
  await (FontLoader('Lora')..addFont(lire('assets/polices/Lora.ttf'))).load();
}

Directory? _dossierPolices() {
  const relatif = 'bin/cache/artifacts/material_fonts';
  final racine = Platform.environment['FLUTTER_ROOT'];
  if (racine != null) {
    final d = Directory('$racine/$relatif');
    if (d.existsSync()) return d;
  }
  // flutter_tester vit sous <sdk>/bin/cache/artifacts/engine/... : on remonte
  var courant = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    final d = Directory('${courant.path}/$relatif');
    if (d.existsSync()) return d;
    courant = courant.parent;
  }
  return null;
}
