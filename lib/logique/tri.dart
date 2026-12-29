import 'modeles.dart';
import 'texte.dart';

enum Tri {
  alphabetique('De A à Z'),
  recentes('Dernières ajoutées'),
  notees('Mieux notées'),
  cuisinees('Plus cuisinées'),
  oubliees('Pas faites depuis longtemps');

  const Tri(this.nom);
  final String nom;
}

/// Tri et filtres choisis sur l'accueil, en plus de la recherche.
class Filtres {
  const Filtres({this.tri = Tri.alphabetique, this.categorie = '', this.tempsMax = 0, this.etiquette = ''});

  final Tri tri;

  /// Catégorie, vide pour toutes.
  final String categorie;

  /// Temps total maximum en minutes, 0 pour tous.
  final int tempsMax;
  final String etiquette;

  bool get actifs => tri != Tri.alphabetique || categorie.isNotEmpty || tempsMax > 0 || etiquette.isNotEmpty;

  Filtres avec({Tri? tri, String? categorie, int? tempsMax, String? etiquette}) => Filtres(
        tri: tri ?? this.tri,
        categorie: categorie ?? this.categorie,
        tempsMax: tempsMax ?? this.tempsMax,
        etiquette: etiquette ?? this.etiquette,
      );
}

/// Recettes qui répondent à la recherche et aux filtres, triées.
///
/// Chaque mot cherché doit être trouvé : « poulet citron » cherche les deux.
List<Recette> filtrer(List<Recette> recettes, Filtres f, {String recherche = '', bool favoris = false}) {
  final mots = normaliser(recherche).split(RegExp(r'\s+')).where((m) => m.isNotEmpty).toList();
  final etiquette = normaliser(f.etiquette);
  final liste = recettes.where((r) {
    if (favoris && !r.favori) return false;
    if (f.categorie.isNotEmpty && r.categorie != f.categorie) return false;
    if (f.tempsMax > 0 && (r.tempsTotal == 0 || r.tempsTotal > f.tempsMax)) return false;
    if (etiquette.isNotEmpty && !r.etiquettes.any((e) => normaliser(e) == etiquette)) return false;
    if (mots.isEmpty) return true;
    final texte = normaliser([r.titre, r.categorie, ...r.ingredients, ...r.etiquettes].join(' '));
    return mots.every(texte.contains);
  }).toList();
  String derniere(Recette r) => r.cuisinee.isEmpty ? '' : r.cuisinee.first;
  liste.sort((a, b) {
    final n = switch (f.tri) {
      Tri.alphabetique => 0,
      Tri.recentes => b.ajouteeLe.compareTo(a.ajouteeLe),
      Tri.notees => b.note.compareTo(a.note),
      Tri.cuisinees => b.cuisinee.length.compareTo(a.cuisinee.length),
      Tri.oubliees => derniere(a).compareTo(derniere(b)),
    };
    return n != 0 ? n : normaliser(a.titre).compareTo(normaliser(b.titre));
  });
  return liste;
}

/// Étiquettes utilisées dans le carnet, sans doublon d'accent ou de majuscule.
List<String> toutesEtiquettes(List<Recette> recettes) {
  final vues = <String, String>{};
  for (final e in recettes.expand((r) => r.etiquettes)) {
    if (e.trim().isNotEmpty) vues.putIfAbsent(normaliser(e), () => e.trim());
  }
  return vues.values.toList()..sort((a, b) => normaliser(a).compareTo(normaliser(b)));
}
