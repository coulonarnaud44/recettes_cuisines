import 'dart:convert';

import 'import_recette.dart';
import 'modeles.dart';

/// Adresse web contenue dans un court texte partagé (« Gratin https://… »).
///
/// Un long texte est une recette copiée : le lien qu'il contient est ignoré.
Uri? trouverLien(String texte) {
  if (texte.trim().length > 600) return null;
  final m = RegExp(r'https?://[^\s<>"]+', caseSensitive: false).firstMatch(texte);
  final u = m == null ? null : Uri.tryParse(m[0]!.replaceFirst(RegExp(r'[.,;)]+$'), ''));
  return u != null && u.host.contains('.') ? u : null;
}

/// Lit la recette d'une page web, et l'adresse de sa photo.
///
/// Presque tous les sites de cuisine décrivent leurs recettes pour les moteurs
/// de recherche (schema.org/Recipe) : c'est bien plus sûr que le texte affiché,
/// qui ne sert qu'en secours. Renvoie null si la page n'a pas de recette.
({Recette recette, String image})? lireRecettePage(String html, Uri page) {
  final blocs = RegExp(r'<script[^>]*application/ld\+json[^>]*>(.*?)</script>', dotAll: true, caseSensitive: false)
      .allMatches(html);
  for (final b in blocs) {
    Object? json;
    try {
      // Certains sites laissent des retours à la ligne bruts dans les textes
      json = jsonDecode(b[1]!.replaceAll(RegExp(r'[\x00-\x1f]'), ' '));
    } on FormatException {
      continue;
    }
    final d = _chercher(json);
    if (d == null) continue;
    final r = _convertir(d, page);
    if (r.ingredients.isEmpty && r.etapes.isEmpty) continue;
    final image = _adresseImage(d['image']);
    return (recette: r, image: image.isEmpty ? '' : page.resolve(image).toString());
  }
  final r = decouperRecette(texteHtml(html));
  return r == null || r.ingredients.isEmpty || r.etapes.isEmpty
      ? null
      : (recette: r.avecMot(_source(r.mot, page)), image: '');
}

bool _estRecette(Object? type) => type is List ? type.any(_estRecette) : '$type'.split('/').last == 'Recipe';

Map<String, dynamic>? _chercher(Object? json) {
  if (json is List) {
    for (final e in json) {
      final r = _chercher(e);
      if (r != null) return r;
    }
  } else if (json is Map<String, dynamic>) {
    if (_estRecette(json['@type'])) return json;
    for (final v in json.values) {
      if (v is! Map && v is! List) continue;
      final r = _chercher(v);
      if (r != null) return r;
    }
  }
  return null;
}

Recette _convertir(Map<String, dynamic> d, Uri page) {
  final titre = texteHtml('${d['name'] ?? d['headline'] ?? ''}').trim();
  final ingredients = _textes(d['recipeIngredient'] ?? d['ingredients']);
  var preparation = _minutes(d['prepTime']);
  final cuisson = _minutes(d['cookTime']), total = _minutes(d['totalTime']);
  if (preparation == 0 && cuisson == 0) preparation = total;
  return Recette(
    titre: titre.isEmpty ? 'Recette importée' : (titre.length > 120 ? titre.substring(0, 120) : titre),
    categorie: _categorie('${d['recipeCategory'] ?? ''}') ?? devinerCategorie(titre, ingredients),
    preparation: preparation,
    cuisson: cuisson,
    parts: _parts(d['recipeYield']),
    ingredients: ingredients,
    etapes: _etapes(d['recipeInstructions']),
    mot: _source('', page),
  );
}

String _source(String mot, Uri page) => '${mot.isEmpty ? '' : '$mot\n'}Source : $page';

List<String> _textes(Object? v) => (v is List ? v : [?v])
    .map((e) => corrigerOe(texteHtml('$e').replaceAll(RegExp(r'\s+'), ' ').trim()))
    .where((e) => e.isNotEmpty)
    .toList();

/// Les étapes sont, selon les sites, un seul texte, une liste de textes, une
/// liste d'objets, ou des sections contenant elles-mêmes des étapes.
List<String> _etapes(Object? v) {
  final sortie = <String>[];
  void lire(Object? e) {
    if (e is List) {
      e.forEach(lire);
    } else if (e is Map) {
      e['itemListElement'] != null ? lire(e['itemListElement']) : lire(e['text'] ?? e['name']);
    } else if (e is String) {
      for (final l in texteHtml(e).split('\n')) {
        final propre = l.replaceFirst(RegExp(r'^\s*(?:[ée]tape\s*)?\d{1,2}\s*[.):-]\s*(?=\D)', caseSensitive: false), '');
        final s = propre.replaceAll(RegExp(r'\s+'), ' ').trim();
        if (s.length > 2) sortie.add(corrigerOe(s));
      }
    }
  }

  lire(v);
  // Tout en un seul paragraphe : une étape par phrase
  if (sortie.length == 1 && sortie.first.length > 200) {
    return sortie.first.split(RegExp(r'(?<=[a-zà-ÿ)][.!])\s+(?=[A-ZÀ-Ý])'));
  }
  return sortie;
}

/// Durée au format ISO 8601 : PT1H15M, P0DT0H20M.
int _minutes(Object? v) {
  final m = RegExp(r'^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:\d+(?:\.\d+)?S)?)?$', caseSensitive: false)
      .firstMatch('$v'.trim());
  if (m == null) return 0;
  int n(int i) => int.parse(m[i] ?? '0');
  return n(1) * 1440 + n(2) * 60 + n(3);
}

int _parts(Object? v) {
  for (final e in v is List ? v : [v]) {
    final n = int.tryParse(RegExp(r'\d+').firstMatch('$e')?[0] ?? '');
    if (n != null && n > 0 && n < 1000) return n;
  }
  return 4;
}

String? _categorie(String v) {
  final s = v.toLowerCase();
  const mots = {
    'dessert': 'Dessert', 'gâteau': 'Dessert', 'goûter': 'Goûter', 'apéri': 'Apéritif', 'entrée': 'Entrée', //
    'accompagnement': 'Accompagnement', 'boisson': 'Boisson', 'cocktail': 'Boisson', 'sauce': 'Sauce',
    'petit-déj': 'Petit-déjeuner', 'petit déj': 'Petit-déjeuner', 'plat': 'Plat',
  };
  for (final e in mots.entries) {
    if (s.contains(e.key)) return e.value;
  }
  return null;
}

String _adresseImage(Object? v) => switch (v) {
      String s => s,
      List l when l.isNotEmpty => _adresseImage(l.first),
      Map m => _adresseImage(m['url'] ?? m['contentUrl']),
      _ => '',
    };

const _entites = {
  'amp': '&', 'lt': '<', 'gt': '>', 'quot': '"', 'apos': "'", 'nbsp': ' ', 'rsquo': '’', 'lsquo': '‘', //
  'eacute': 'é', 'egrave': 'è', 'ecirc': 'ê', 'agrave': 'à', 'acirc': 'â', 'ccedil': 'ç', 'icirc': 'î',
  'ocirc': 'ô', 'ucirc': 'û', 'ugrave': 'ù', 'oelig': 'œ', 'deg': '°', 'frac12': '½', 'frac14': '¼', 'frac34': '¾',
  'laquo': '«', 'raquo': '»', 'hellip': '…', 'ndash': '–', 'mdash': '—', 'euml': 'ë', 'iuml': 'ï', 'Eacute': 'É',
};

/// Texte lisible d'un morceau de page web, une ligne par bloc.
String texteHtml(String html) => html
    .replaceAll(RegExp(r'<(script|style|noscript|svg)\b.*?</\1>', dotAll: true, caseSensitive: false), ' ')
    .replaceAll(RegExp(r'<(br|/p|/li|/div|/h\d|/tr|/section)\b[^>]*>', caseSensitive: false), '\n')
    .replaceAll(RegExp(r'<[a-zA-Z/!][^>]*>'), '')
    .replaceAllMapped(RegExp(r'&(?:#(\d{1,6})|#x([0-9a-fA-F]{1,5})|([a-zA-Z]+\d*));'), (m) {
      final code = m[1] != null ? int.parse(m[1]!) : (m[2] != null ? int.parse(m[2]!, radix: 16) : null);
      if (code == null) return _entites[m[3]!] ?? m[0]!;
      return code > 0 && code <= 0x10ffff && (code < 0xd800 || code > 0xdfff) ? String.fromCharCode(code) : '';
    });
