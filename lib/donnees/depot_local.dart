import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import 'depot.dart';

/// Carnet rangé sur cet appareil seulement : sert tant que le partage n'est pas
/// configuré, et dans les tests.
class DepotLocal implements Depot {
  DepotLocal._(this._prefs);

  static Future<DepotLocal> ouvrir() async {
    final depot = DepotLocal._(await SharedPreferences.getInstance());
    for (final cle in depot._prefs.getKeys()) {
      final p = cle.split('/');
      if (p.length != 3 || p[0] != _prefixe) continue;
      try {
        final champs = jsonDecode(depot._prefs.getString(cle)!) as Map<String, dynamic>;
        depot._collection(p[1])[p[2]] = champs;
      } on Object {
        continue; // entrée illisible : on la laisse de côté sans l'effacer
      }
    }
    return depot;
  }

  static const _prefixe = 'carnet';
  final SharedPreferences _prefs;
  final _donnees = <String, Map<String, Map<String, dynamic>>>{};
  final _changements = StreamController<String>.broadcast();
  final _erreurs = StreamController<String>.broadcast();
  final _alea = Random.secure();

  Map<String, Map<String, dynamic>> _collection(String nom) => _donnees.putIfAbsent(nom, () => {});

  List<Document> _documents(String collection, String? recetteId) => [
        for (final e in _collection(collection).entries)
          if (recetteId == null || e.value['rid'] == recetteId) (id: e.key, champs: {...e.value}),
      ];

  @override
  Stream<Lot> ecouter(String collection, {String? recetteId}) {
    late StreamController<Lot> sortie;
    StreamSubscription<String>? abonnement;
    void envoyer() => sortie.add((documents: _documents(collection, recetteId), aJour: true));
    sortie = StreamController<Lot>(
      onListen: () {
        envoyer();
        abonnement = _changements.stream.where((c) => c == collection).listen((_) => envoyer());
      },
      onCancel: () => abonnement?.cancel(),
    );
    return sortie.stream;
  }

  @override
  Future<Map<String, dynamic>?> lire(String collection, String id) async => _collection(collection)[id];

  @override
  Future<List<Document>> lireTout(String collection, {String? recetteId}) async =>
      _documents(collection, recetteId);

  @override
  void poser(String collection, String id, Map<String, dynamic> champs) {
    _collection(collection)[id] = {...champs};
    _ecrire(collection, id);
  }

  @override
  void modifier(String collection, String id, Map<String, dynamic> champs) {
    final actuel = _collection(collection)[id];
    if (actuel == null) return;
    actuel.addAll(champs);
    _ecrire(collection, id);
  }

  @override
  void changerListe(String collection, String id, String champ, String valeur, {required bool ajouter}) {
    final actuel = _collection(collection)[id];
    if (actuel == null) return;
    final liste = [...(actuel[champ] as List? ?? const [])]..remove(valeur);
    actuel[champ] = ajouter ? [...liste, valeur] : liste;
    _ecrire(collection, id);
  }

  @override
  void supprimer(String collection, String id) {
    _collection(collection).remove(id);
    unawaited(_prefs.remove('$_prefixe/$collection/$id'));
    _changements.add(collection);
  }

  @override
  String nouvelId() {
    const lettres = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(20, (_) => lettres[_alea.nextInt(lettres.length)]).join();
  }

  @override
  Stream<String> get erreurs => _erreurs.stream;

  void _ecrire(String collection, String id) {
    _changements.add(collection);
    unawaited(_enregistrer('$_prefixe/$collection/$id', jsonEncode(_collection(collection)[id])));
  }

  Future<void> _enregistrer(String cle, String valeur) async {
    try {
      if (await _prefs.setString(cle, valeur)) return;
    } on Object {
      // Dans un navigateur, la place est limitée à quelques Mo : dit plus bas
    }
    _erreurs.add("Plus de place sur cet appareil : la dernière modification n'est pas enregistrée.");
  }
}
