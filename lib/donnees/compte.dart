import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

typedef Membre = ({String courriel, bool admin});

/// Comptes et invitations.
///
/// Un compte ne suffit pas : son adresse doit être confirmée et figurer dans la
/// collection `membres`. C'est `firestore.rules` qui l'impose, côté serveur.
abstract final class Compte {
  static FirebaseAuth get _auth => FirebaseAuth.instance;
  static CollectionReference<Map<String, dynamic>> get _membres =>
      FirebaseFirestore.instance.collection('membres');

  static Stream<User?> get changements => _auth.userChanges();
  static String get courriel => _auth.currentUser?.email?.toLowerCase() ?? '';

  static Future<void> connecter(String courriel, String motDePasse) =>
      _auth.signInWithEmailAndPassword(email: courriel, password: motDePasse);

  static Future<void> creer(String courriel, String motDePasse) async {
    final c = await _auth.createUserWithEmailAndPassword(email: courriel, password: motDePasse);
    await c.user?.sendEmailVerification();
  }

  static Future<void> motDePasseOublie(String courriel) => _auth.sendPasswordResetEmail(email: courriel);
  static Future<void> renvoyerConfirmation() async => _auth.currentUser?.sendEmailVerification();

  /// Relit le compte après un clic sur le lien de confirmation.
  ///
  /// Le jeton est renouvelé en premier : dès que le compte est relu, l'appli
  /// interroge le carnet, et un ancien jeton serait refusé par le serveur.
  static Future<bool> verifierConfirmation() async {
    await _auth.currentUser?.getIdToken(true);
    await _auth.currentUser?.reload();
    return _auth.currentUser?.emailVerified ?? false;
  }

  static Future<void> deconnecter() => _auth.signOut();

  /// Invitation de la personne connectée : null si elle n'est pas invitée.
  /// Rien n'est émis tant que seul l'appareil, sans le serveur, répond non.
  static Stream<Membre?> get invitation => _membres
      .doc(courriel)
      .snapshots(includeMetadataChanges: true)
      .where((d) => d.exists || !d.metadata.isFromCache)
      .map((d) => d.exists ? _lire(d.id, d.data()!) : null)
      .distinct();

  static Stream<List<Membre>> get membres => _membres.snapshots().map((s) =>
      [for (final d in s.docs) _lire(d.id, d.data())]..sort((a, b) => a.courriel.compareTo(b.courriel)));

  static Membre _lire(String id, Map<String, dynamic> d) => (courriel: id, admin: d['role'] == 'admin');

  static Future<void> inviter(String courriel) => _membres.doc(courriel).set({'role': 'membre'});
  static Future<void> retirer(String courriel) => _membres.doc(courriel).delete();
}

/// Message clair pour une erreur de connexion.
String messageErreur(Object e) => switch (e is FirebaseException ? e.code : '') {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' =>
        'Adresse ou mot de passe incorrect.',
      'email-already-in-use' => 'Un compte existe déjà avec cette adresse : connectez-vous.',
      'weak-password' => 'Mot de passe trop court : 6 caractères au minimum.',
      'invalid-email' => "Cette adresse e-mail n'est pas valide.",
      'too-many-requests' => 'Trop de tentatives. Patientez quelques minutes.',
      'network-request-failed' || 'unavailable' => 'Pas de connexion Internet.',
      'permission-denied' => "Ce compte n'a pas le droit de faire cela.",
      _ => "L'opération a échoué, réessayez.",
    };
