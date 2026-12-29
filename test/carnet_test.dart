import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:recettes_des_coulons/donnees/carnet.dart';
import 'package:recettes_des_coulons/donnees/depot.dart';
import 'package:recettes_des_coulons/donnees/depot_local.dart';
import 'package:recettes_des_coulons/donnees/photos.dart';
import 'package:recettes_des_coulons/donnees/sauvegarde.dart';
import 'package:recettes_des_coulons/logique/dates.dart';
import 'package:recettes_des_coulons/logique/modeles.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tarte = Recette(titre: 'Tarte', parts: 4, ingredients: ['250 g de farine', '3 pommes'], etapes: ['Cuire']);

Future<(DepotLocal, Carnet)> _ouvrir() async {
  final d = await DepotLocal.ouvrir();
  final c = Carnet(d);
  addTearDown(c.dispose);
  await pumpEventQueue();
  return (d, c);
}

Uint8List _image(int l, int h) => img.encodePng(img.fill(img.Image(width: l, height: h), color: img.ColorRgb8(200, 80, 40)));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferences.resetStatic();
  });

  test('modifier une fiche garde favori, note et compteur', () async {
    final (_, c) = await _ouvrir();
    final id = c.enregistrer(_tarte);
    await pumpEventQueue();
    c
      ..basculerFavori(c.recette(id)!)
      ..noter(c.recette(id)!, 4);
    expect(c.cuisineeAujourdhui(c.recette(id)!), isTrue);
    await pumpEventQueue();
    expect(c.cuisineeAujourdhui(c.recette(id)!), isFalse, reason: 'une seule fois par jour');
    c.enregistrer(Recette(id: id, titre: 'Tarte Tatin'));
    await pumpEventQueue();
    final r = c.recette(id)!;
    expect((r.titre, r.favori, r.note, r.cuisinee.length), ('Tarte Tatin', true, 4, 1));
  });

  test('le carnet est retrouvé après redémarrage', () async {
    final (_, c) = await _ouvrir();
    final id = c.enregistrer(_tarte);
    await pumpEventQueue();
    final (_, c2) = await _ouvrir();
    expect(c2.recette(id)?.titre, 'Tarte');
  });

  test('corbeille : 30 jours, puis effacement avec photo et journal', () async {
    final (d, c) = await _ouvrir();
    final vieille = c.enregistrer(_tarte), recente = c.enregistrer(_tarte);
    c.ajouterNote(NoteJournal(recetteId: vieille, date: '2026-01-01', texte: 'Bon'));
    d.poser(Collections.photos, vieille, {'photo': 'x'});
    int ilYA(int j) => DateTime.now().subtract(Duration(days: j)).millisecondsSinceEpoch;
    d
      ..modifier(Collections.recettes, vieille, {'deleted': ilYA(31)})
      ..modifier(Collections.recettes, recente, {'deleted': ilYA(29)});
    await pumpEventQueue();
    final (d2, c2) = await _ouvrir();
    await pumpEventQueue();
    expect(c2.corbeille.map((r) => r.id), [recente]);
    expect(await d2.lireTout(Collections.journal), isEmpty);
    expect(await d2.lire(Collections.photos, vieille), isNull);
    c2.restaurer(c2.corbeille.single);
    await pumpEventQueue();
    expect(c2.recettes.single.id, recente);
  });

  test('la semaine part aux courses, doublons additionnés', () async {
    final (_, c) = await _ouvrir();
    final id = c.enregistrer(_tarte);
    await pumpEventQueue();
    final jours = semaine(0);
    c
      ..planifier('${cleJour(jours[0])}-midi', recette: c.recette(id))
      ..planifier('${cleJour(jours[6])}-soir', recette: c.recette(id))
      ..planifier('${cleJour(jours[2])}-soir', texte: 'Restes');
    await pumpEventQueue();
    final b = c.ajouterSemaineAuxCourses(jours);
    expect((b.articles, b.repas), (4, 2));
    await pumpEventQueue();
    expect({for (final a in c.articles) a.nom: a.quantite}, {'farine': 500, 'pommes': 6});
    c.cocher(c.articles.first, true);
    await pumpEventQueue();
    expect(c.viderCoches(), hasLength(1));
    await pumpEventQueue();
    expect(c.articles, hasLength(1));
  });

  test('la recette ajustée part aux courses avec les bonnes quantités', () async {
    final (_, c) = await _ouvrir();
    final id = c.enregistrer(_tarte);
    await pumpEventQueue();
    c.ajouterRecetteAuxCourses(c.recette(id)!, 1.5);
    await pumpEventQueue();
    expect(c.articles.map((a) => a.quantite), [375, 4.5]);
  });

  test('photo réduite, vignette carrée', () async {
    final p = await preparerPhoto(_image(3000, 1500));
    final g = img.decodeJpg(octetsPhoto(p.grande)!)!, v = img.decodeJpg(octetsPhoto(p.vignette)!)!;
    expect((g.width, g.height), (1100, 550));
    expect((v.width, v.height), (168, 168));
    expect(preparerPhoto(Uint8List.fromList([1, 2, 3])), throwsFormatException);
  });

  test('sauvegarde puis restauration à l\'identique sur un carnet vide', () async {
    final (d, c) = await _ouvrir();
    final id = c.enregistrer(_tarte, photo: await preparerPhoto(_image(400, 300)));
    c
      ..planifier('2026-12-29-midi', texte: 'Restes')
      ..ajouterNote(NoteJournal(recetteId: id, date: '2026-12-01', texte: 'Très bon'));
    await pumpEventQueue();
    final fichier = await creerSauvegarde(d);

    SharedPreferences.setMockInitialValues({});
    SharedPreferences.resetStatic();
    final (d2, c2) = await _ouvrir();
    await Sauvegarde.lire(fichier).restaurer(d2);
    await pumpEventQueue();
    final r = c2.recette(id)!;
    expect(r.ingredients, _tarte.ingredients);
    expect(r.vignette, isNotEmpty);
    expect(await c2.photoDe(id), startsWith('data:image/jpeg'));
    expect(c2.planning['2026-12-29-midi']?.texte, 'Restes');
    expect((await c2.journalDe(id).first).single.texte, 'Très bon');
  });

  test('fichier de la page Claude d\'origine', () async {
    final (d, c) = await _ouvrir();
    final photo = 'data:image/png;base64,${base64Encode(_image(20, 20))}';
    await Sauvegarde.lire(utf8.encode(jsonEncode({
      'app': 'recettes-des-coulons',
      'version': 1,
      'date': '2026-12-16T10:00:00.000Z',
      'recipes': [
        {'id': 'a1', 'title': 'Crêpes', 'cat': 'Dessert', 'prep': 10, 'cook': 20, 'serv': 4, 'tags': ['rapide'],
          'ingr': ['250 g de farine'], 'steps': ['Mélanger'], 'notes': '', 'photo': photo, 'fav': true, 'rating': 5,
          'cooked': ['2026-12-10', '2026-12-15'], 'updated': 1},
        {'id': '../mauvais', 'title': 'Id interdit'},
        {'id': 'b2'},
      ],
      'plan': {'2026-12-17-soir': {'rid': 'a1', 'date': '2026-12-17'}, 'nimporte': {}},
      'journal': [{'id': 'j1', 'rid': 'a1', 'date': '2026-12-15', 'text': 'Miam', 'photo': '', 'at': 5}],
    }))).restaurer(d);
    await pumpEventQueue();
    final r = c.recettes.single;
    expect((r.titre, r.favori, r.note, r.aPhoto, r.cuisinee.first), ('Crêpes', true, 5, true, '2026-12-15'));
    expect(c.planning.keys, ['2026-12-17-soir']);
    expect(c.planning.values.single.texte, 'Crêpes');
  });

  test('un fichier étranger est refusé', () {
    for (final s in ['', 'abc', '[]', '{}', '{"app":"autre","recipes":[]}']) {
      expect(() => Sauvegarde.lire(utf8.encode(s)), throwsFormatException, reason: s);
    }
  });

  test('annuler un ajout aux courses rend la liste d\'avant', () async {
    final (_, c) = await _ouvrir();
    final id = c.enregistrer(_tarte);
    c.ajouterArticles(const [Article(nom: 'farine', quantite: 100, unite: 'g')]);
    await pumpEventQueue();
    final b = c.ajouterRecetteAuxCourses(c.recette(id)!, 1);
    await pumpEventQueue();
    expect({for (final a in c.articles) a.nom: a.quantite}, {'farine': 350, 'pommes': 3});
    b.annuler();
    await pumpEventQueue();
    expect({for (final a in c.articles) a.nom: a.quantite}, {'farine': 100});
  });

  test('envoi du carnet d\'essai : une recette déjà partagée est gardée', () async {
    final (d, c) = await _ouvrir();
    final id = c.enregistrer(_tarte);
    await pumpEventQueue();
    final fichier = Sauvegarde.lire(await creerSauvegarde(d));
    c.enregistrer(Recette(id: id, titre: 'Tarte modifiée'));
    await fichier.restaurer(d, garderExistantes: true);
    await pumpEventQueue();
    expect(c.recettes.single.titre, 'Tarte modifiée');
    await fichier.restaurer(d);
    await pumpEventQueue();
    expect(c.recettes.single.titre, 'Tarte');
  });

  test('idée de repas : pas un plat déjà prévu cette semaine', () async {
    final (_, c) = await _ouvrir();
    final prevue = c.enregistrer(_tarte), libre = c.enregistrer(_tarte);
    c.enregistrer(const Recette(titre: 'Glace', categorie: 'Dessert'));
    await pumpEventQueue();
    c.planifier('2026-12-30-soir', recette: c.recette(prevue));
    await pumpEventQueue();
    for (var i = 0; i < 20; i++) {
      expect(c.idee('2026-12-29-midi', Random(i))?.id, libre);
    }
  });
}
