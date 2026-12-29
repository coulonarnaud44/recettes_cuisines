const jours = ['Lundi', 'Mardi', 'Mercredi', 'Jeudi', 'Vendredi', 'Samedi', 'Dimanche'];
const _mois = [
  'janv.', 'févr.', 'mars', 'avr.', 'mai', 'juin', //
  'juil.', 'août', 'sept.', 'oct.', 'nov.', 'déc.',
];

final formatJour = RegExp(r'^\d{4}-\d{2}-\d{2}$');

/// Date au format AAAA-MM-JJ, utilisée comme clé dans les données.
String cleJour(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime lireJour(String cle) {
  final p = cle.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}

/// « 3 janv. », avec l'année si ce n'est pas l'année en cours.
String jourCourt(String cle) {
  if (!formatJour.hasMatch(cle)) return cle;
  final d = lireJour(cle);
  final annee = d.year == DateTime.now().year ? '' : ' ${d.year}';
  return '${d.day} ${_mois[d.month - 1]}$annee';
}

String jourLong(DateTime d) =>
    '${cleJour(d) == cleJour(DateTime.now()) ? "Aujourd'hui" : jours[d.weekday - 1]} ${jourCourt(cleJour(d))}';

/// Les 7 jours de la semaine, du lundi au dimanche, décalés de [decalage] semaines.
///
/// Les jours sont calculés par le calendrier et non par ajout de 24 h, sinon
/// le changement d'heure décale les dates.
List<DateTime> semaine(int decalage, {DateTime? maintenant}) {
  final d = maintenant ?? DateTime.now();
  final lundi = d.day - (d.weekday - 1) + decalage * 7;
  return [for (var i = 0; i < 7; i++) DateTime(d.year, d.month, lundi + i)];
}

/// « 45 min », « 1 h 05 » ; vide pour 0.
String duree(int minutes) {
  if (minutes <= 0) return '';
  final h = minutes ~/ 60, m = minutes % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h ${m.toString().padLeft(2, '0')}';
}
