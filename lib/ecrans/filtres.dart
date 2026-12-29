import 'package:flutter/material.dart';

import '../composants/communs.dart';
import '../logique/dates.dart';
import '../logique/modeles.dart';
import '../logique/texte.dart';
import '../logique/tri.dart';
import '../theme.dart';

/// Fenêtre « Trier et filtrer » ; chaque choix s'applique tout de suite.
Future<void> ouvrirFiltres(
  BuildContext context, {
  required Filtres filtres,
  required List<Recette> recettes,
  required int Function(Filtres) compter,
  required ValueChanged<Filtres> surChoix,
}) =>
    ouvrirFeuille<void>(context, titre: 'Trier et filtrer', contenu: (_) {
      var f = filtres;
      final etiquettes = toutesEtiquettes(recettes);
      final presentes = [for (final c in categories) if (recettes.any((r) => r.categorie == c)) c];
      return StatefulBuilder(builder: (context, rafraichir) {
        void changer(Filtres nouveau) {
          rafraichir(() => f = nouveau);
          surChoix(nouveau);
        }

        Widget groupe<T>(String nom, List<(T, String)> choix, T actuel, void Function(T) choisir) => Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Champ(
                nom: nom,
                child: Wrap(spacing: 8, runSpacing: 2, children: [
                  for (final (valeur, texte) in choix)
                    ChoiceChip(
                      label: Text(texte),
                      selected: valeur == actuel,
                      onSelected: (_) => choisir(valeur),
                    ),
                ]),
              ),
            );

        final n = compter(f);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          groupe('Trier', [for (final t in Tri.values) (t, t.nom)], f.tri, (t) => changer(f.avec(tri: t))),
          groupe('Temps total', [(0, 'Tous'), for (final m in const [20, 30, 45, 60]) (m, '${duree(m)} max')],
              f.tempsMax, (m) => changer(f.avec(tempsMax: m))),
          if (presentes.length > 1)
            groupe('Catégorie', [('', 'Toutes'), for (final c in presentes) (c, c)], f.categorie,
                (c) => changer(f.avec(categorie: c))),
          if (etiquettes.isNotEmpty)
            groupe('Étiquette', [('', 'Toutes'), for (final e in etiquettes) (e, '#$e')], f.etiquette,
                (e) => changer(f.avec(etiquette: e))),
          const SizedBox(height: 18),
          DeuxBoutons(
            gauche: OutlinedButton(
                onPressed: f.actifs ? () => changer(const Filtres()) : null, child: const Text('Tout effacer')),
            droite: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(n == 0 ? 'Aucune recette' : 'Voir ${pluriel(n, 'recette')}',
                    style: TextStyle(color: Teintes.de(context).surBleu))),
          ),
        ]);
      });
    });
