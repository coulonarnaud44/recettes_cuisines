import 'courses.dart' show devinerRayon, rayons;

const categories = [
  'Apéritif', 'Entrée', 'Plat', 'Accompagnement', 'Dessert', 'Goûter', //
  'Petit-déjeuner', 'Boisson', 'Sauce', 'Autre',
];

// Lecture prudente : les données viennent du serveur ou d'un fichier, un champ
// absent ou mal typé ne doit jamais empêcher d'ouvrir le carnet.
String _texte(Object? v) => v is String ? v : '';
int _entier(Object? v) => v is num && v.isFinite ? v.round() : 0;
List<String> _liste(Object? v) => v is List ? v.whereType<String>().toList() : [];

/// Une recette. Les noms des champs enregistrés sont ceux du carnet d'origine,
/// pour que ses fichiers de sauvegarde restent lisibles.
class Recette {
  const Recette({
    this.id = '',
    required this.titre,
    this.categorie = 'Plat',
    this.preparation = 0,
    this.cuisson = 0,
    this.parts = 4,
    this.etiquettes = const [],
    this.ingredients = const [],
    this.etapes = const [],
    this.mot = '',
    this.vignette = '',
    this.aPhoto = false,
    this.favori = false,
    this.note = 0,
    this.cuisinee = const [],
    this.supprimeeLe = 0,
    this.ajouteeLe = 0,
  });

  factory Recette.lire(String id, Map<String, dynamic> d) {
    final cat = _texte(d['cat']);
    return Recette(
      id: id,
      titre: _texte(d['title']).trim().isEmpty ? 'Sans nom' : _texte(d['title']).trim(),
      categorie: categories.contains(cat) ? cat : 'Autre',
      preparation: _entier(d['prep']).clamp(0, 99999),
      cuisson: _entier(d['cook']).clamp(0, 99999),
      parts: _entier(d['serv']).clamp(0, 999),
      etiquettes: _liste(d['tags']),
      ingredients: _liste(d['ingr']),
      etapes: _liste(d['steps']),
      mot: _texte(d['notes']),
      vignette: _texte(d['thumb']),
      aPhoto: d['hasPhoto'] == true,
      favori: d['fav'] == true,
      note: _entier(d['rating']).clamp(0, 5),
      cuisinee: _liste(d['cooked'])..sort((a, b) => b.compareTo(a)),
      supprimeeLe: _entier(d['deleted']),
      // Les fiches de la page d'origine n'ont que la date de modification
      ajouteeLe: _entier(d['created'] ?? d['updated']),
    );
  }

  final String id;
  final String titre;
  final String categorie;
  final int preparation;
  final int cuisson;
  final int parts;
  final List<String> etiquettes;
  final List<String> ingredients;
  final List<String> etapes;

  /// Le mot de la cuisinière.
  final String mot;

  /// Petite photo de la liste ; la grande est rangée à part, sinon ouvrir la
  /// liste téléchargerait toutes les photos.
  final String vignette;
  final bool aPhoto;
  final bool favori;
  final int note;

  /// Jours où le plat a été fait (AAAA-MM-JJ), du plus récent au plus ancien.
  final List<String> cuisinee;

  /// Date de mise à la corbeille en millisecondes, 0 si la recette est active.
  final int supprimeeLe;

  /// Date d'ajout en millisecondes, pour trier par nouveauté.
  final int ajouteeLe;

  int get tempsTotal => preparation + cuisson;

  Recette avecMot(String mot) => Recette.lire(id, {...tousLesChamps(), 'notes': mot});

  /// Champs saisis dans le formulaire. Favori, note et compteur n'y sont pas :
  /// enregistrer la fiche n'écrase donc pas ce qu'un proche vient de changer.
  Map<String, dynamic> champsFiche() => {
        'title': titre,
        'cat': categorie,
        'prep': preparation,
        'cook': cuisson,
        'serv': parts,
        'tags': etiquettes,
        'ingr': ingredients,
        'steps': etapes,
        'notes': mot,
      };

  Map<String, dynamic> tousLesChamps() => {
        ...champsFiche(),
        'thumb': vignette,
        'hasPhoto': aPhoto,
        'fav': favori,
        'rating': note,
        'cooked': cuisinee,
        'deleted': supprimeeLe,
        'created': ajouteeLe,
      };
}

class Article {
  const Article({
    this.id = '',
    required this.nom,
    this.quantite,
    this.unite = '',
    this.coche = false,
    this.origine = '',
    this.rayon = '',
    this.ajouteLe = 0,
  });

  factory Article.lire(String id, Map<String, dynamic> d) {
    final q = d['qty'];
    return Article(
      id: id,
      nom: _texte(d['t']),
      quantite: q is num && q > 0 && q.isFinite ? q.toDouble() : null,
      unite: _texte(d['unit']),
      coche: d['done'] == true,
      origine: _texte(d['src']),
      rayon: _texte(d['aisle']),
      ajouteLe: _entier(d['at']),
    );
  }

  final String id;
  final String nom;
  final double? quantite;
  final String unite;
  final bool coche;

  /// Recettes d'où vient l'article, séparées par des virgules.
  final String origine;

  /// Rayon choisi à la main ; vide = rayon deviné.
  final String rayon;
  final int ajouteLe;

  String get rayonEffectif => rayons.containsKey(rayon) ? rayon : devinerRayon(nom);

  /// Copie de l'article ; un paramètre absent garde la valeur actuelle.
  Article copie({String? id, double? quantite, String? origine}) => Article(
        id: id ?? this.id,
        nom: nom,
        quantite: quantite ?? this.quantite,
        unite: unite,
        coche: coche,
        origine: origine ?? this.origine,
        rayon: rayon,
        ajouteLe: ajouteLe,
      );

  Map<String, dynamic> champs() => {
        't': nom,
        'qty': quantite,
        'unit': unite,
        'done': coche,
        'src': origine,
        'aisle': rayon,
        'at': ajouteLe,
      };
}

/// Repas prévu : une recette du carnet, ou une simple note (« Restes »).
class Repas {
  const Repas({this.recetteId = '', this.texte = ''});

  factory Repas.lire(Map<String, dynamic> d) =>
      Repas(recetteId: _texte(d['rid']), texte: _texte(d['txt']));

  final String recetteId;

  /// Note libre, ou titre de la recette au moment où elle a été planifiée :
  /// le planning reste lisible si la recette est supprimée ensuite.
  final String texte;

  Map<String, dynamic> champs(String cle) =>
      {'rid': recetteId, 'txt': texte, 'date': cle.substring(0, 10)};
}

/// Clé d'un repas : « 2026-12-29-midi » ou « 2026-12-29-soir ».
final formatRepas = RegExp(r'^\d{4}-\d{2}-\d{2}-(midi|soir)$');

class NoteJournal {
  const NoteJournal({
    this.id = '',
    required this.recetteId,
    required this.date,
    this.texte = '',
    this.photo = '',
    this.ajouteLe = 0,
  });

  factory NoteJournal.lire(String id, Map<String, dynamic> d) => NoteJournal(
        id: id,
        recetteId: _texte(d['rid']),
        date: _texte(d['date']),
        texte: _texte(d['text']),
        photo: _texte(d['photo']),
        ajouteLe: _entier(d['at']),
      );

  final String id;
  final String recetteId;
  final String date;
  final String texte;
  final String photo;
  final int ajouteLe;

  Map<String, dynamic> champs() =>
      {'rid': recetteId, 'date': date, 'text': texte, 'photo': photo, 'at': ajouteLe};
}
