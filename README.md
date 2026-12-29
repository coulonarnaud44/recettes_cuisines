# Recettes des Coulons

Carnet de recettes familial partagé (Android et navigateur) : recettes, planning des repas,
liste de courses, étape par étape avec minuteurs.

- Tests : `flutter test` (captures d'écran : `CAPTURES=1 flutter test test/ecrans_test.dart`)
- Android : `flutter build apk --release`
- Web : `flutter build web --release --no-web-resources-cdn`

Sans réglage, l'appli tourne en mode essai : le carnet reste sur l'appareil.

## Activer le partage (Firebase, offre gratuite)

1. Sur console.firebase.google.com, créer un projet.
2. Authentication : activer « Adresse e-mail/Mot de passe ».
3. Firestore Database : créer la base en mode production, région européenne.
4. Coller `firestore.rules` dans l'onglet Règles, puis publier.
5. Créer la collection `membres` avec un document dont l'identifiant est l'adresse e-mail de la
   personne qui gère le carnet (en minuscules) et le champ texte `role` = `admin`.
6. Paramètres du projet : ajouter une appli Web et une appli Android
   (`com.coulons.recettes_des_coulons`), puis recopier leurs valeurs dans
   `lib/donnees/config_firebase.dart`.

Les autres personnes sont ensuite invitées depuis l'appli : Compte > Inviter.

## Essayer le partage sans projet Firebase

Avec l'émulateur Firebase (Java 25 ou plus récent) :

1. `firebase emulators:start --only auth,firestore --project demo-recettes`
2. `python outils/tester_regles.py` vérifie qui peut lire et écrire quoi, et crée des comptes
   fictifs (`chef@essai.fr` gère le carnet, mot de passe `secret1`). Il vide l'émulateur à chaque fois.
3. `flutter run -d chrome --dart-define=EMULATEUR=true`
