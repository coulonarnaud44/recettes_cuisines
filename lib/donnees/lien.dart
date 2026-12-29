import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../logique/import_lien.dart';
import '../logique/modeles.dart';
import 'photos.dart';

const _entetes = {'User-Agent': 'Mozilla/5.0 (Linux; Android 14) Mobile', 'Accept-Language': 'fr'};
const _delai = Duration(seconds: 20);

/// Va lire une recette sur un site, avec sa photo quand elle est disponible.
///
/// Renvoie null si la page ne contient pas de recette. Lève une exception si
/// elle est injoignable, ce qui est le cas général dans un navigateur : il
/// interdit à une page d'en lire une autre.
Future<({Recette recette, PhotoPrete? photo})?> importerLien(Uri lien, {http.Client? client}) async {
  final c = client ?? http.Client();
  try {
    final rep = await c.get(lien, headers: kIsWeb ? null : _entetes).timeout(_delai);
    if (rep.statusCode != 200) throw http.ClientException('Réponse ${rep.statusCode}', lien);
    final lu = lireRecettePage(_texte(rep), lien);
    if (lu == null) return null;
    return (recette: lu.recette, photo: await _photo(c, lu.image));
  } finally {
    if (client == null) c.close();
  }
}

/// Sans encodage annoncé, le paquet http suppose du latin-1 et casse les accents.
String _texte(http.Response rep) {
  final type = rep.headers['content-type']?.toLowerCase() ?? '';
  return type.contains('8859') ? latin1.decode(rep.bodyBytes) : utf8.decode(rep.bodyBytes, allowMalformed: true);
}

/// Une photo absente ou illisible n'empêche pas d'importer la recette.
Future<PhotoPrete?> _photo(http.Client c, String adresse) async {
  final u = Uri.tryParse(adresse);
  if (u == null || !u.isScheme('https')) return null;
  try {
    final rep = await c.get(u, headers: kIsWeb ? null : _entetes).timeout(_delai);
    if (rep.statusCode != 200 || rep.bodyBytes.length > 12 * 1024 * 1024) return null;
    return await preparerPhoto(rep.bodyBytes);
  } on Exception catch (e) {
    debugPrint('Photo du site non reprise : $e');
    return null;
  }
}
