const _accents = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ã': 'a', 'ç': 'c', //
  'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', 'î': 'i', 'ï': 'i', 'í': 'i',
  'ô': 'o', 'ö': 'o', 'ó': 'o', 'ù': 'u', 'û': 'u', 'ü': 'u', 'ú': 'u',
  'ÿ': 'y', 'ñ': 'n', 'œ': 'oe', 'æ': 'ae', '’': "'",
};

/// Texte sans majuscules ni accents, pour comparer et chercher.
String normaliser(String s) =>
    s.toLowerCase().split('').map((c) => _accents[c] ?? c).join();

/// Clé de comparaison de deux articles : « Tomates » et « tomate » se valent.
String cleArticle(String s) => normaliser(s)
    .trim()
    .split(RegExp(r'\s+'))
    .map((m) => m.length > 3 ? m.replaceFirst(RegExp(r'[sx]$'), '') : m)
    .join(' ');

String majuscule(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// « 1 recette », « 3 recettes ».
String pluriel(int n, String mot) =>
    '$n ${n > 1 ? mot.split(' ').map((m) => '${m}s').join(' ') : mot}';
