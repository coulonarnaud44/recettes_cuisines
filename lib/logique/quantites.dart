/// Quantité lue au début d'une ligne : « 200 g de farine », « 2 à 3 carottes ».
class Quantite {
  const Quantite(this.valeur, this.reste, {this.max, this.lien = ''});

  final double valeur;

  /// Haut de la fourchette (« 2 à 3 ») et mot qui la relie, sinon null.
  final double? max;
  final String lien;

  /// Texte qui suit la quantité, espace compris.
  final String reste;
}

const _nombre = r'(?:\d+\s+\d+\s*/\s*\d+|\d+\s*/\s*\d+|\d+(?:[.,]\d+)?(?:\s?[½¼¾⅓⅔])?|[½¼¾⅓⅔])';
final _debut = RegExp('^\\s*($_nombre)(.*)\$');
final _suite = RegExp('^(\\s*(?:à|-|–|ou)\\s*)($_nombre)(?![\\d%])(.*)\$');
const _fractions = {'½': 0.5, '¼': 0.25, '¾': 0.75, '⅓': 1 / 3, '⅔': 2 / 3};

double? _valeur(String texte) {
  var s = texte.trim();
  var total = 0.0;
  if (s.isNotEmpty && _fractions.containsKey(s[s.length - 1])) {
    total = _fractions[s[s.length - 1]]!;
    s = s.substring(0, s.length - 1).trim();
    if (s.isEmpty) return total;
  }
  final f = RegExp(r'^(?:(\d+)\s+)?(\d+)\s*/\s*(\d+)$').firstMatch(s);
  if (f != null) {
    final diviseur = int.parse(f[3]!);
    if (diviseur == 0) return null;
    return int.parse(f[1] ?? '0') + int.parse(f[2]!) / diviseur;
  }
  final v = double.tryParse(s.replaceFirst(',', '.'));
  return v == null ? null : v + total;
}

/// Lit la quantité en tête de ligne, ou null si la ligne n'en a pas.
Quantite? lireQuantite(String ligne) {
  final m = _debut.firstMatch(ligne);
  if (m == null) return null;
  final v = _valeur(m[1]!);
  if (v == null) return null;
  final s = _suite.firstMatch(m[2]!);
  final max = s == null ? null : _valeur(s[2]!);
  if (s != null && max != null && max > v) {
    return Quantite(v, s[3]!, max: max, lien: s[1]!);
  }
  return Quantite(v, m[2]!);
}

/// Nombre à la française, arrondi pour la cuisine : 0,33 ; 1,5 ; 350.
String ecrireNombre(double v) {
  final arrondi = v >= 20 ? v.roundToDouble() : (v * 100).round() / 100;
  return arrondi == arrondi.roundToDouble()
      ? arrondi.round().toString()
      : arrondi.toString().replaceFirst('.', ',');
}

/// Ligne d'ingrédient recalculée : la quantité à part pour la mettre en valeur.
({String quantite, String reste}) ajuster(String ligne, double facteur) {
  final q = lireQuantite(ligne);
  if (q == null) return (quantite: '', reste: ligne);
  if (facteur == 1) {
    // Sans changement de parts, on garde l'écriture d'origine (« 1/2 »)
    final fin = ligne.length - q.reste.length;
    return (quantite: ligne.substring(0, fin).trim(), reste: q.reste);
  }
  final max = q.max == null ? '' : '${q.lien}${ecrireNombre(q.max! * facteur)}';
  return (quantite: '${ecrireNombre(q.valeur * facteur)}$max', reste: q.reste);
}
