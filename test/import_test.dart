import 'package:flutter_test/flutter_test.dart';
import 'package:recettes_des_coulons/logique/import_recette.dart';

void main() {
  test('page Marmiton copiée', () {
    final r = decouperRecette('''
Accueil
Recettes
Gratin dauphinois
Gratin dauphinois
4.8/5
125 commentaires
1h15
facile
bon marché
Ingrédients
4
personnes
-
+
1 kg
pommes de terre
50 cl
crème liquide
1 gousse
ail
Sel
Ajouter à la liste de courses
Ustensiles
1 four
Préparation
Temps total :
1h15
Préparation :
15 min
Repos :
-
Cuisson :
1 h
Étape 1
Pommes de terre
Éplucher et couper les pommes de terre en rondelles.

Étape 2
Cuire 1 heure à 180 °C.

Note de l'auteur :
« Encore meilleur réchauffé »
Commentaires
Super recette !
''')!;
    expect(r.titre, 'Gratin dauphinois');
    expect(r.parts, 4);
    expect(r.ingredients, ['1 kg pommes de terre', '50 cl crème liquide', '1 gousse ail', 'Sel']);
    expect(r.etapes, ['Éplucher et couper les pommes de terre en rondelles.', 'Cuire 1 heure à 180 °C.']);
    expect(r.mot, 'Encore meilleur réchauffé');
    expect((r.preparation, r.cuisson), (15, 60));
    expect(r.categorie, 'Plat');
  });

  test('blog avec listes numérotées', () {
    final r = decouperRecette('''
Gâteau au yaourt de Mamie
Temps de préparation : 10 min
Temps de cuisson : 35 min
Pour 6 personnes
Ingrédients :
- 1 yaourt
- 3 oeufs
- 2 pots de sucre
Préparation :
1. Mélanger le yaourt et le sucre.
2. Ajouter les oeufs
un par un.
3. Cuire 35 min.
Bon appétit !
''')!;
    expect(r.titre, 'Gâteau au yaourt de Mamie');
    expect((r.preparation, r.cuisson, r.parts), (10, 35, 6));
    expect(r.ingredients, ['1 yaourt', '3 œufs', '2 pots de sucre']);
    expect(r.etapes, ['Mélanger le yaourt et le sucre.', 'Ajouter les œufs un par un.', 'Cuire 35 min.']);
    expect(r.categorie, 'Dessert');
  });

  test('photo de livre : pas de titres, phrases coupées', () {
    final r = decouperRecette('''
TARTE AUX POIREAUX
Pour 6 personnes
1 pâte brisée
4 poireaux
20 cl de crème
Sel, poivre
Lavez les poireaux et cou-
pez-les en rondelles. Faites-les
fondre 20 minutes.
Versez sur la pâte et enfournez.
''', depuisPhoto: true)!;
    expect(r.titre, 'Tarte aux poireaux');
    expect(r.parts, 6);
    expect(r.categorie, 'Plat', reason: 'poireaux ne veut pas dire poire');
    expect(r.ingredients, ['1 pâte brisée', '4 poireaux', '20 cl de crème', 'Sel, poivre']);
    expect(r.etapes, [
      'Lavez les poireaux et coupez-les en rondelles. Faites-les fondre 20 minutes.',
      'Versez sur la pâte et enfournez.',
    ]);
  });

  test('titre Ingrédients seul', () {
    final r = decouperRecette('Riz au lait\nIngrédients\n1 l de lait\n100 g de riz\nFaire bouillir le lait.')!;
    expect(r.ingredients, ['1 l de lait', '100 g de riz']);
    expect(r.etapes, ['Faire bouillir le lait.']);
  });

  test('textes sans recette', () {
    expect(decouperRecette(''), isNull);
    expect(decouperRecette('Bonjour,\nà demain.'), isNull);
    expect(decouperRecette('Ingrédients'), isNull);
    expect(decouperRecette('Préparation'), isNull);
  });

  test('tartes sucrées et salées', () {
    String categorie(String titre) => decouperRecette('$titre\nIngrédients\n1 pâte')!.categorie;
    expect(categorie('Tarte aux pommes'), 'Dessert');
    expect(categorie('Tarte aux poires et amandes'), 'Dessert');
    expect(categorie('Tarte aux pommes de terre'), 'Plat');
  });
}
