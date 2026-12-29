import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Réglages du projet Firebase, à recopier depuis la console Firebase
/// (Paramètres du projet > Vos applications).
///
/// Ces valeurs ne sont pas des secrets : elles sont lisibles dans toute appli
/// Firebase. L'accès aux recettes est protégé par `firestore.rules`.
/// Tant qu'elles sont vides, l'appli tourne en mode essai, sur l'appareil seul.
abstract final class ConfigFirebase {
  static const _projet = '';
  static const _expediteur = '';
  static const _cleWeb = '';
  static const _appliWeb = '';
  static const _cleAndroid = '';
  static const _appliAndroid = '';

  /// Essais sur ce PC avec l'émulateur Firebase :
  /// `flutter run -d chrome --dart-define=EMULATEUR=true`.
  static const emulateur = bool.fromEnvironment('EMULATEUR');

  static bool get prete => emulateur || _projet.isNotEmpty && options.apiKey.isNotEmpty && options.appId.isNotEmpty;

  static FirebaseOptions get options => emulateur
      ? const FirebaseOptions(
          apiKey: 'essai', appId: '1:1:web:1', messagingSenderId: '1', projectId: 'demo-recettes')
      : FirebaseOptions(
        apiKey: kIsWeb ? _cleWeb : _cleAndroid,
        appId: kIsWeb ? _appliWeb : _appliAndroid,
        messagingSenderId: _expediteur,
        projectId: _projet,
        authDomain: kIsWeb ? '$_projet.firebaseapp.com' : null,
      );
}
