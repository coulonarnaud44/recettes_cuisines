/// Durée trouvée dans une étape, qui devient un bouton de minuteur.
typedef DureeEtape = ({Duration duree, String texte});

final _motif = RegExp(
  r'(\d+)\s*h(?:eures?)?\s*(?:et\s*)?(\d{1,2})(?!\d)(?:\s*(?:minutes?|mins?|mn)\b)?'
  r'|(\d+(?:[.,]\d+)?)\s*(?:(?:à|-|–|ou)\s*(\d+(?:[.,]\d+)?)\s*)?(heures?|h|minutes?|mins?|mn|secondes?|sec)(?![a-zà-ÿ])',
  caseSensitive: false,
);

/// Relève les durées écrites dans une étape (« 45 minutes », « 1 h 30 »).
///
/// Pour une fourchette (« 10 à 15 min »), on prend le début : mieux vaut
/// vérifier le plat trop tôt que trop tard.
List<DureeEtape> trouverDurees(String etape) {
  final resultat = <DureeEtape>[];
  for (final m in _motif.allMatches(etape)) {
    int secondes;
    if (m[1] != null) {
      secondes = (int.parse(m[1]!) * 60 + int.parse(m[2]!)) * 60;
    } else {
      final v = double.parse(m[3]!.replaceFirst(',', '.'));
      final unite = m[5]!.toLowerCase();
      secondes = (v * (unite.startsWith('h') ? 3600 : unite.startsWith('s') ? 1 : 60)).round();
    }
    if (secondes > 0 && secondes <= 86400) {
      resultat.add((duree: Duration(seconds: secondes), texte: m[0]!.trim()));
    }
  }
  return resultat.take(3).toList();
}
