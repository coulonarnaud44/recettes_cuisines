import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import 'depot.dart';

/// Carnet partagé en direct entre les membres, gardé aussi sur l'appareil pour
/// fonctionner sans réseau.
class DepotFirestore implements Depot {
  DepotFirestore(this._base);

  final FirebaseFirestore _base;
  final _erreurs = StreamController<String>.broadcast();

  Query<Map<String, dynamic>> _requete(String collection, String? recetteId) {
    final c = _base.collection(collection);
    return recetteId == null ? c : c.where('rid', isEqualTo: recetteId);
  }

  List<Document> _documents(QuerySnapshot<Map<String, dynamic>> s) =>
      [for (final d in s.docs) (id: d.id, champs: d.data())];

  @override
  Stream<Lot> ecouter(String collection, {String? recetteId}) => _requete(collection, recetteId)
      .snapshots(includeMetadataChanges: true)
      .map((s) => (documents: _documents(s), aJour: !s.metadata.isFromCache));

  @override
  Future<Map<String, dynamic>?> lire(String collection, String id) async =>
      (await _base.collection(collection).doc(id).get()).data();

  @override
  Future<List<Document>> lireTout(String collection, {String? recetteId}) async =>
      _documents(await _requete(collection, recetteId).get());

  @override
  void poser(String collection, String id, Map<String, dynamic> champs) =>
      _suivre(_base.collection(collection).doc(id).set(champs));

  @override
  void modifier(String collection, String id, Map<String, dynamic> champs) =>
      _suivre(_base.collection(collection).doc(id).update(champs));

  @override
  void changerListe(String collection, String id, String champ, String valeur, {required bool ajouter}) =>
      _suivre(_base.collection(collection).doc(id).update({
        champ: ajouter ? FieldValue.arrayUnion([valeur]) : FieldValue.arrayRemove([valeur]),
      }));

  @override
  void supprimer(String collection, String id) =>
      _suivre(_base.collection(collection).doc(id).delete());

  @override
  String nouvelId() => _base.collection(Collections.recettes).doc().id;

  @override
  Stream<String> get erreurs => _erreurs.stream;

  /// La réponse du serveur n'arrive qu'avec du réseau : on ne l'attend pas, on
  /// signale seulement un refus.
  void _suivre(Future<void> ecriture) {
    unawaited(ecriture.catchError((Object e) {
      debugPrint('Écriture refusée : $e');
      final code = e is FirebaseException ? e.code : '';
      // Élément supprimé entre-temps par quelqu'un d'autre : rien à dire
      if (code == 'not-found') return;
      _erreurs.add(switch (code) {
        'permission-denied' => "Modification refusée : ce compte n'a plus accès au carnet.",
        'resource-exhausted' => 'Le carnet a atteint la limite gratuite du jour. Réessayez demain.',
        _ => "L'enregistrement a échoué, réessayez.",
      });
    }));
  }
}
