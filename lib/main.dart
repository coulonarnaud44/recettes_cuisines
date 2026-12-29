import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'appli.dart';
import 'composants/communs.dart';
import 'donnees/carnet.dart';
import 'donnees/config_firebase.dart';
import 'donnees/depot.dart';
import 'donnees/depot_firestore.dart';
import 'donnees/depot_local.dart';
import 'ecrans/accueil.dart';
import 'ecrans/connexion.dart';
import 'logique/minuteurs.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(Minuteurs.instance.demarrer());
  if (!ConfigFirebase.prete) {
    // Partage pas encore configuré : carnet sur cet appareil seulement
    final depot = await DepotLocal.ouvrir();
    runApp(OuvreCarnet(creer: () => depot, enfant: const Appli(accueil: Accueil())));
    return;
  }
  await Firebase.initializeApp(options: ConfigFirebase.options);
  if (ConfigFirebase.emulateur) {
    await FirebaseAuth.instance.useAuthEmulator('127.0.0.1', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8085);
  }
  await FirebaseAuth.instance.setLanguageCode('fr');
  FirebaseFirestore.instance.settings = FirebaseFirestore.instance.settings.copyWith(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    webPersistentTabManager: const WebPersistentMultipleTabManager(),
  );
  runApp(Portique());
}

/// Appli partagée : le carnet n'est ouvert qu'après vérification de l'accès.
class Portique extends StatelessWidget {
  Portique({super.key});

  // Hors de build : l'appli ne doit pas se reconnecter à chaque affichage
  final _depot = DepotFirestore(FirebaseFirestore.instance);

  @override
  Widget build(BuildContext context) => Portail(
        carnet: (moi) => OuvreCarnet(
          key: ValueKey(moi.courriel),
          creer: () => _depot,
          enfant: Appli(accueil: Accueil(surCompte: (context) => ouvrirCompte(context, moi))),
        ),
      );
}

/// Ouvre le carnet et le referme avec l'appli. Il entoure tout, pour rester
/// accessible aux écrans ouverts par-dessus l'accueil.
class OuvreCarnet extends StatefulWidget {
  const OuvreCarnet({super.key, required this.creer, required this.enfant});
  final Depot Function() creer;
  final Widget enfant;

  @override
  State<OuvreCarnet> createState() => _OuvreCarnetState();
}

class _OuvreCarnetState extends State<OuvreCarnet> {
  late final _carnet = Carnet(widget.creer(), onErreur: annoncer);

  @override
  void dispose() {
    _carnet.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CarnetScope(carnet: _carnet, child: widget.enfant);
}
