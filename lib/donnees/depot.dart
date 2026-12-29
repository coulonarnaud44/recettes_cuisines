/// Collections du carnet.
abstract final class Collections {
  static const recettes = 'recettes';
  static const photos = 'photos';
  static const courses = 'courses';
  static const planning = 'planning';
  static const journal = 'journal';
}

typedef Document = ({String id, Map<String, dynamic> champs});

/// Contenu d'une collection à un instant donné. [aJour] est faux tant que
/// seules les données gardées sur l'appareil ont été lues.
typedef Lot = ({List<Document> documents, bool aJour});

/// Rangement des données du carnet : sur l'appareil ([DepotLocal]) ou partagé
/// entre les membres (DepotFirestore).
///
/// Les écritures ne s'attendent pas : elles sont visibles tout de suite, même
/// sans réseau, et un échec éventuel arrive dans [erreurs].
abstract class Depot {
  /// Suit une collection en direct ; [recetteId] limite aux documents liés à
  /// une recette.
  Stream<Lot> ecouter(String collection, {String? recetteId});

  Future<Map<String, dynamic>?> lire(String collection, String id);
  Future<List<Document>> lireTout(String collection, {String? recetteId});

  /// Crée ou remplace un document entier.
  void poser(String collection, String id, Map<String, dynamic> champs);

  /// Change quelques champs d'un document existant, sans toucher aux autres.
  void modifier(String collection, String id, Map<String, dynamic> champs);

  /// Ajoute ou retire une valeur d'un champ liste, sans perdre l'ajout
  /// simultané d'un autre membre.
  void changerListe(String collection, String id, String champ, String valeur, {required bool ajouter});

  void supprimer(String collection, String id);

  String nouvelId();

  Stream<String> get erreurs;
}
