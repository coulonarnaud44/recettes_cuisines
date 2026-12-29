import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:recettes_des_coulons/donnees/lien.dart';
import 'package:recettes_des_coulons/logique/import_lien.dart';

final _page = Uri.parse('https://exemple.fr/recettes/gratin');
String _html(Object json) =>
    '<html><head><script type="application/ld+json">${jsonEncode(json)}</script></head><body></body></html>';

void main() {
  test('repère le lien d\'un partage, pas celui d\'une longue recette', () {
    expect(trouverLien('Gratin https://www.marmiton.org/recettes/x.aspx.').toString(),
        'https://www.marmiton.org/recettes/x.aspx');
    expect(trouverLien('Ingrédients\n200 g de farine'), isNull);
    expect(trouverLien('${'mot ' * 200} https://exemple.fr'), isNull);
    expect(trouverLien('https://rien'), isNull);
  });

  test('recette décrite dans un @graph, à la Marmiton', () {
    final r = lireRecettePage(
        _html({
          '@graph': [
            {'@type': 'WebSite', 'name': 'Site'},
            {
              '@type': ['Recipe'],
              'name': 'Gratin d&#039;hiver',
              'recipeCategory': 'Plat principal',
              'prepTime': 'PT15M',
              'cookTime': 'PT1H5M',
              'recipeYield': ['6', '6 personnes'],
              'image': [{'url': '/img/g.jpg'}],
              'recipeIngredient': ['1.5 kg de pommes de terre', '3 oeufs', ' '],
              'recipeInstructions': [
                {'@type': 'HowToSection', 'itemListElement': [
                  {'@type': 'HowToStep', 'text': '<p>1. Éplucher.</p><p>2. Couper.</p>'}]},
                {'@type': 'HowToStep', 'text': 'Cuire 1 h.'},
              ],
            },
          ],
        }),
        _page)!;
    expect(r.recette.titre, "Gratin d'hiver");
    expect((r.recette.preparation, r.recette.cuisson, r.recette.parts), (15, 65, 6));
    expect(r.recette.ingredients, ['1.5 kg de pommes de terre', '3 œufs']);
    expect(r.recette.etapes, ['Éplucher.', 'Couper.', 'Cuire 1 h.']);
    expect(r.recette.categorie, 'Plat');
    expect(r.image, 'https://exemple.fr/img/g.jpg');
    expect(r.recette.mot, contains('https://exemple.fr/recettes/gratin'));
  });

  test('instructions en un seul texte', () {
    final texte = 'Mélanger la farine et le lait. ${'Bien fouetter pour éviter les grumeaux. ' * 5}Cuire.';
    final r = lireRecettePage(
        _html({'@type': 'Recipe', 'name': 'Crêpes', 'recipeIngredient': 'farine', 'recipeInstructions': texte}), _page)!;
    expect(r.recette.etapes.first, 'Mélanger la farine et le lait.');
    expect(r.recette.etapes.last, 'Cuire.');
  });

  test('page sans données structurées : le texte sert de secours', () {
    final r = lireRecettePage(
        '<style>p{}</style><h1>Riz au lait</h1><h2>Ingr&eacute;dients</h2><ul><li>1 l de lait</li><li>100 g de riz</li></ul>'
        '<h2>Préparation</h2><p>Faire bouillir le lait.</p>',
        _page)!;
    expect(r.recette.titre, 'Riz au lait');
    expect(r.recette.ingredients, ['1 l de lait', '100 g de riz']);
    expect(lireRecettePage('<h1>Contact</h1>', _page), isNull);
    expect(lireRecettePage('<script type="application/ld+json">{cassé</script>', _page), isNull);
  });

  test('téléchargement : accents, photo reprise, erreurs', () async {
    final jpeg = img.encodeJpg(img.Image(width: 50, height: 40));
    http.Client site(int code) => MockClient((q) async => q.url.path.endsWith('.jpg')
        ? http.Response.bytes(jpeg, 200)
        : http.Response.bytes(
            utf8.encode(_html({'@type': 'Recipe', 'name': 'Crème brûlée', 'recipeIngredient': ['1 œuf'], 'image': 'a.jpg'})),
            code,
            headers: {'content-type': 'text/html'}));
    final r = (await importerLien(_page, client: site(200)))!;
    expect(r.recette.titre, 'Crème brûlée');
    expect(r.photo?.vignette, startsWith('data:image/jpeg'));
    await expectLater(importerLien(_page, client: site(403)), throwsA(isA<http.ClientException>()));
  });
}
