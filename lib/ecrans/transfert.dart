import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../composants/communs.dart';
import '../donnees/carnet.dart';
import '../donnees/depot_local.dart';
import '../donnees/sauvegarde.dart';
import '../logique/texte.dart';

const _cle = 'essai_transfere';

/// Propose d'envoyer au carnet partagé les recettes saisies en mode essai.
///
/// Reposée à chaque ouverture tant que l'envoi n'est pas fait. Le carnet
/// d'essai n'est jamais effacé, et rien n'est remplacé dans le carnet partagé.
Future<void> proposerTransfert(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  if (prefs.getBool(_cle) ?? false) return;
  final essai = await DepotLocal.ouvrir();
  final s = Sauvegarde.lire(await creerSauvegarde(essai));
  if (s.nombreRecettes == 0 || !context.mounted) return;
  final depot = CarnetScope.of(context).depot;
  final accord = await confirmer(
    context,
    titre: 'Envoyer vos recettes ?',
    texte: 'Cet appareil contient ${pluriel(s.nombreRecettes, 'recette')} du mode essai. '
        'Les ajouter au carnet partagé ? Rien ne sera remplacé.',
    action: 'Envoyer',
    refus: 'Plus tard',
    danger: false,
  );
  if (!accord) return;
  try {
    await s.restaurer(depot, garderExistantes: true);
    await prefs.setBool(_cle, true);
    annoncer('Recettes ajoutées au carnet partagé');
  } on Object catch (e) {
    debugPrint('Transfert : $e');
    annoncer("L'envoi n'a pas abouti. Il sera proposé à la prochaine ouverture.");
  }
}
