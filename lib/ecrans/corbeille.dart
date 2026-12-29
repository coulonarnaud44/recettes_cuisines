import 'package:flutter/material.dart';

import '../composants/communs.dart';
import '../donnees/carnet.dart';
import '../logique/texte.dart';
import '../theme.dart';

/// Recettes supprimées, gardées 30 jours.
Future<void> ouvrirCorbeille(BuildContext context) => ouvrirFeuille<void>(
      context,
      titre: 'Corbeille',
      contenu: (context) {
        final t = Teintes.de(context);
        final carnet = CarnetScope.of(context);
        final corbeille = carnet.corbeille;
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Indication(corbeille.isEmpty
              ? 'La corbeille est vide.'
              : 'Les recettes sont effacées automatiquement après $joursCorbeille jours.'),
          for (final r in corbeille)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(r.titre, style: corps(16, t.encre, graisse: 600)),
                    Text('Encore ${pluriel(carnet.joursRestants(r).clamp(1, joursCorbeille), 'jour')}',
                        style: corps(13, t.discret)),
                  ]),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () {
                    carnet.restaurer(r);
                    annoncer('Recette remise dans le carnet');
                  },
                  child: const Text('Restaurer'),
                ),
                IconButton(
                  tooltip: 'Effacer définitivement',
                  icon: Icon(Icons.delete_forever_outlined, color: t.rouge),
                  onPressed: () async {
                    if (await confirmer(context,
                        titre: 'Effacer pour de bon ?',
                        texte: '« ${r.titre} », sa photo et son journal seront effacés définitivement.',
                        action: 'Effacer')) {
                      await carnet.effacer(r);
                    }
                  },
                ),
              ]),
            ),
          const SizedBox(height: 14),
          OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
        ]);
      },
    );
