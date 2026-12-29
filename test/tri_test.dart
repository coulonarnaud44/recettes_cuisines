import 'package:flutter_test/flutter_test.dart';
import 'package:recettes_des_coulons/logique/modeles.dart';
import 'package:recettes_des_coulons/logique/partage.dart';
import 'package:recettes_des_coulons/logique/tri.dart';

const _liste = [
  Recette(titre: 'Éclair', categorie: 'Dessert', preparation: 60, note: 5, ajouteeLe: 1, etiquettes: ['Fête']),
  Recette(titre: 'Dinde', preparation: 20, note: 2, ajouteeLe: 3, cuisinee: ['2026-12-01'], ingredients: ['1 citron']),
  Recette(titre: 'Flan', categorie: 'Dessert', ajouteeLe: 2, favori: true, cuisinee: ['2026-11-01', '2026-10-01'], etiquettes: ['fete']),
];

List<String> _titres(Filtres f, {String recherche = '', bool favoris = false}) =>
    filtrer(_liste, f, recherche: recherche, favoris: favoris).map((r) => r.titre).toList();

void main() {
  test('tris', () {
    expect(_titres(const Filtres()), ['Dinde', 'Éclair', 'Flan']);
    expect(_titres(const Filtres(tri: Tri.recentes)), ['Dinde', 'Flan', 'Éclair']);
    expect(_titres(const Filtres(tri: Tri.notees)), ['Éclair', 'Dinde', 'Flan']);
    expect(_titres(const Filtres(tri: Tri.cuisinees)), ['Flan', 'Dinde', 'Éclair']);
    expect(_titres(const Filtres(tri: Tri.oubliees)), ['Éclair', 'Flan', 'Dinde']);
  });

  test('filtres et recherche', () {
    expect(_titres(const Filtres(tempsMax: 30)), ['Dinde'], reason: 'sans temps indiqué : exclue');
    expect(_titres(const Filtres(etiquette: 'Fête')), ['Éclair', 'Flan']);
    expect(_titres(const Filtres(categorie: 'Dessert')), ['Éclair', 'Flan']);
    expect(_titres(const Filtres(), recherche: 'dinde CITRON'), ['Dinde']);
    expect(_titres(const Filtres(), favoris: true), ['Flan']);
    expect(toutesEtiquettes(_liste), ['Fête']);
  });

  test('recette envoyée par message', () {
    const r = Recette(titre: 'Crêpes', preparation: 10, ingredients: ['250 g de farine'], etapes: ['Mélanger'], mot: 'Miam');
    expect(texteRecette(r, facteur: 2, parts: 8),
        'Crêpes\n\nPréparation : 10 min\nPour 8 personnes\n\nIngrédients\n- 500 g de farine\n\nPréparation\n1. Mélanger\n\nAstuce\nMiam');
  });
}
