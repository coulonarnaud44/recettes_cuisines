import 'package:flutter_test/flutter_test.dart';
import 'package:recettes_des_coulons/logique/courses.dart';
import 'package:recettes_des_coulons/logique/dates.dart';
import 'package:recettes_des_coulons/logique/durees.dart';
import 'package:recettes_des_coulons/logique/modeles.dart';
import 'package:recettes_des_coulons/logique/quantites.dart';

String _ajuste(String l, double k) {
  final a = ajuster(l, k);
  return '${a.quantite}${a.reste}';
}

Article _article(String ligne, {String origine = ''}) {
  final a = lireArticle(ligne);
  return Article(nom: a.nom, quantite: a.quantite, unite: a.unite, origine: origine);
}

void main() {
  test('les quantités suivent le nombre de parts', () {
    expect(_ajuste('200 g de farine', 1.5), '300 g de farine');
    expect(_ajuste('1/2 citron', 2), '1 citron');
    expect(_ajuste('1 1/2 verre de lait', 2), '3 verre de lait');
    expect(_ajuste('½ botte de persil', 2), '1 botte de persil');
    expect(_ajuste('1,5 kg de bœuf', 0.5), '0,75 kg de bœuf');
    expect(_ajuste('2 à 3 carottes', 2), '4 à 6 carottes');
    expect(_ajuste('2-3 carottes', 2), '4-6 carottes');
    expect(_ajuste('Sel, poivre', 3), 'Sel, poivre');
    expect(_ajuste('1/2 citron', 1), '1/2 citron', reason: "l'écriture d'origine est gardée");
    expect(_ajuste('1/0 citron', 2), '1/0 citron');
  });

  test('lecture des articles', () {
    void verifie(String l, String nom, double? q, String u) =>
        expect(lireArticle(l), (nom: nom, quantite: q, unite: u), reason: l);
    verifie('1 kg de farine', 'farine', 1, 'kg');
    verifie('10 œufs', 'œufs', 10, '');
    verifie("20 cl d'huile d'olive", "huile d'olive", 20, 'cl');
    verifie('2 dl de lait', 'lait', 20, 'cl');
    verifie('2 à 3 tomates', 'tomates', 3, '');
    verifie('sel', 'sel', null, '');
    verifie('3 boîtes de thon', 'thon', 3, 'boîte');
  });

  test('les doublons s\'additionnent', () {
    var n = 0;
    String id() => 'n${n++}';
    final un = fusionner([], [_article('250 g de farine', origine: 'Crêpes')], id);
    final deux = fusionner(un, [_article('100 g de farine', origine: 'Tarte')], id);
    expect(deux.single.id, un.single.id);
    expect(deux.single.quantite, 350);
    expect(deux.single.origine, 'Crêpes, Tarte');

    final kilo = fusionner(un, [_article('1 kg de Farine')], id);
    expect(kilo.single.quantite, 1250, reason: 'kg et g se convertissent');
    expect(fusionner([], [_article('1 tomate'), _article('2 tomates')], id).single.quantite, 3);
    expect(fusionner([], [_article('sel'), _article('sel')], id), hasLength(1));
    expect(fusionner([], [_article('1 paquet de riz'), _article('200 g de riz')], id), hasLength(2),
        reason: 'unités incompatibles : deux lignes');
    const coche = Article(id: 'x', nom: 'lait', quantite: 1, unite: 'l', coche: true);
    expect(fusionner([coche], [_article('1 l de lait')], id).single.id, isNot('x'),
        reason: 'un article déjà dans le panier ne bouge plus');
  });

  test('tri par rayon', () {
    const attendus = {
      'farine': 'suc', 'œufs': 'cr', 'Pommes de terre': 'fl', 'lait de coco': 'sal', 'sucre glace': 'suc', //
      'glace vanille': 'su', 'blancs de poulet': 'vi', "jaunes d'œufs": 'cr', "jus d'orange": 'bo',
      'jus de citron': 'fl', "huile d'olive": 'sal', 'choux': 'fl', 'chocolat noir': 'suc',
      'baguette': 'bou', 'papier toilette': 'ma', 'concentré de tomates': 'sal', 'tomates': 'fl',
      'vinaigre': 'sal', 'vin blanc': 'bo', 'crème fraîche': 'cr', 'pâtes': 'sal', 'pâte feuilletée': 'cr',
      'steak haché': 'vi', 'fromage râpé': 'cr', 'machin': 'au', 'ail': 'fl', 'eau': 'bo', 'poireaux': 'fl',
    };
    for (final e in attendus.entries) {
      expect(devinerRayon(e.key), e.value, reason: e.key);
    }
  });

  test('texte de la liste à envoyer', () {
    final l = [
      _article('1 kg de farine'), _article('10 œufs'), _article('sel'), _article("20 cl d'huile"), _article('2 paquets de riz'), //
      const Article(nom: 'beurre', coche: true),
    ];
    expect(texteListe(l), "- 10 œufs\n- Sel\n- 20 cl d'huile\n- 2 paquets de riz\n- 1 kg de farine");
  });

  test('durées des étapes', () {
    List<int> min(String s) => trouverDurees(s).map((d) => d.duree.inMinutes).toList();
    expect(min('Cuire 45 minutes à 180 °C.'), [45]);
    expect(min('Laisser lever 1 h 30 puis cuire 20 min'), [90, 20]);
    expect(min('Repos 1 heure et 15 minutes'), [75]);
    expect(min('Cuire 10 à 15 min'), [10]);
    expect(min('Pendant 1h, puis 2 heures'), [60, 120]);
    expect(min('Ajouter 3 œufs et 200 g de farine'), isEmpty);
    expect(trouverDurees('Mixer 30 secondes').single.duree.inSeconds, 30);
    expect(min('Enfourner 1 h 180 °C'), [60]);
  });

  test('semaines du lundi au dimanche, changement d\'heure compris', () {
    final s = semaine(0, maintenant: DateTime(2027, 1, 3)); // un dimanche
    expect(cleJour(s.first), '2026-12-28');
    expect(cleJour(s.last), '2027-01-03');
    expect(semaine(0, maintenant: DateTime(2026, 10, 25, 23)).map(cleJour).toSet(), hasLength(7));
    expect(cleJour(semaine(1, maintenant: DateTime(2026, 3, 25)).first), '2026-03-30');
    expect(duree(65), '1 h 05');
  });
}
