import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Textes et liens envoyés à l'appli par « Partager » (Android seulement).
abstract final class PartageRecu {
  static const _canal = MethodChannel('recettes/partage');

  /// Appelle [recevoir] pour le partage qui a ouvert l'appli, puis les suivants.
  static Future<void> ecouter(void Function(String texte) recevoir) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    Future<void> prendre() async {
      try {
        final texte = await _canal.invokeMethod<String>('prendre');
        if (texte != null && texte.trim().isNotEmpty) recevoir(texte.trim());
      } on MissingPluginException {
        return; // tests
      }
    }

    _canal.setMethodCallHandler((_) => prendre());
    await prendre();
  }

  static void arreter() => _canal.setMethodCallHandler(null);
}
