import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recettes_des_coulons/appli.dart';
import 'package:recettes_des_coulons/donnees/alarmes.dart';
import 'package:recettes_des_coulons/donnees/carnet.dart';
import 'package:recettes_des_coulons/donnees/depot_local.dart';
import 'package:recettes_des_coulons/ecrans/accueil.dart';
import 'package:recettes_des_coulons/logique/dates.dart';
import 'package:recettes_des_coulons/logique/minuteurs.dart';
import 'package:recettes_des_coulons/logique/modeles.dart';
import 'package:recettes_des_coulons/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'outils/polices.dart';

/// CAPTURES=1 flutter test test/ecrans_test.dart -> build/captures
final _captures = Platform.environment['CAPTURES'] == '1';
final _cle = GlobalKey();

const _gratin = Recette(
  titre: 'Gratin dauphinois de Mamie Jacqueline',
  preparation: 20,
  cuisson: 75,
  parts: 4,
  etiquettes: ['hiver', 'famille'],
  ingredients: ['1 kg de pommes de terre', '50 cl de crème', "1 gousse d'ail", 'Sel, poivre'],
  etapes: ['Éplucher les pommes de terre et les couper en rondelles.', 'Cuire 1 h 15 à 160 °C.', 'Servir.'],
  mot: 'Encore meilleur réchauffé le lendemain.',
);

class _SansAlarme extends Alarmes {
  @override
  bool get disponibles => false;
}

Future<Carnet> _lancer(WidgetTester t, {Size taille = const Size(360, 640), bool sombre = false}) async {
  SharedPreferences.setMockInitialValues({});
  SharedPreferences.resetStatic();
  t.view.physicalSize = taille * 2;
  t.view.devicePixelRatio = 2;
  t.platformDispatcher.platformBrightnessTestValue = sombre ? Brightness.dark : Brightness.light;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearPlatformBrightnessTestValue);
  final depot = await DepotLocal.ouvrir();
  await t.pumpWidget(RepaintBoundary(
      key: _cle, child: OuvreCarnet(creer: () => depot, enfant: const Appli(accueil: Accueil()))));
  await t.pumpAndSettle();
  return CarnetScope.of(t.element(find.byType(Accueil)));
}

Future<void> _capture(WidgetTester t, String nom) async {
  if (!_captures) return;
  await t.runAsync(() async {
    final image = await (_cle.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    File('build/captures/$nom.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _toucher(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await chargerPolices();
    Minuteurs.sonnerie = () async {};
    Minuteurs.alarmes = _SansAlarme();
    Minuteurs.garderEcranAllume = (_) async {};
  });

  testWidgets('créer une recette, la retrouver par ingrédient', (t) async {
    final c = await _lancer(t);
    await _capture(t, '01_vide');
    await _toucher(t, find.byTooltip('Ajouter une recette'));
    await _capture(t, '02_formulaire');
    await _toucher(t, find.text('Enregistrer'));
    expect(find.text('Donnez un nom à la recette.'), findsWidgets);
    await t.enterText(find.byType(TextField).first, 'Soupe');
    final ingredients = find.widgetWithText(TextField, '1 kg de pommes de terre\n50 cl de crème');
    await t.ensureVisible(ingredients);
    await t.enterText(ingredients, '- 3 Poireaux\n\n1 l de bouillon');
    await _toucher(t, find.text('Enregistrer'));
    expect(c.recettes.single.ingredients, ['3 Poireaux', '1 l de bouillon']);
    expect(find.text('Soupe'), findsOneWidget);

    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'POIREAU');
    await t.pumpAndSettle();
    expect(find.text('Soupe'), findsOneWidget);
    await t.enterText(find.byType(TextField).first, 'chocolat');
    await t.pumpAndSettle();
    expect(find.text('Aucune recette trouvée.'), findsOneWidget);
  });

  testWidgets('quitter le formulaire demande confirmation', (t) async {
    await _lancer(t);
    await _toucher(t, find.byTooltip('Ajouter une recette'));
    await t.enterText(find.byType(TextField).first, 'Brouillon');
    await _toucher(t, find.text('Annuler'));
    expect(find.text('Quitter sans enregistrer ?'), findsOneWidget);
    await _toucher(t, find.text('Quitter'));
    expect(find.byType(Accueil), findsOneWidget);
  });

  testWidgets('importer un texte remplit la fiche', (t) async {
    await _lancer(t);
    await _toucher(t, find.byTooltip('Ajouter une recette'));
    await _toucher(t, find.text('Importer un lien, un texte, une photo'));
    await t.enterText(find.byType(TextField), 'Crêpes\nIngrédients\n250 g de farine\nPréparation\nMélanger le tout.');
    await _capture(t, '03_import');
    await _toucher(t, find.text('Remplir la fiche'));
    expect(find.text('Crêpes'), findsOneWidget);
    expect(find.text('250 g de farine'), findsOneWidget);
  });

  testWidgets('fiche : parts, courses, planning, cuisinée, corbeille', (t) async {
    final c = await _lancer(t);
    c.enregistrer(_gratin);
    await t.pumpAndSettle();
    await _capture(t, '04_liste');
    await _toucher(t, find.text(_gratin.titre));
    await _capture(t, '05_fiche');
    await _toucher(t, find.byTooltip('Plus de parts'));
    await _toucher(t, find.byTooltip('Plus de parts'));
    expect(find.textContaining('1,5 kg de pommes'), findsOneWidget);
    await _toucher(t, find.text('Aux courses'));
    expect(c.articles.first.quantite, 1.5);
    await _toucher(t, find.text("Cuisinée aujourd'hui"));
    expect(c.recettes.single.cuisinee, [cleJour(DateTime.now())]);
    await _toucher(t, find.byTooltip('4 sur 5'));
    expect(c.recettes.single.note, 4);
    await _toucher(t, find.text('Planifier'));
    await _capture(t, '06_planifier');
    await _toucher(t, find.text('Midi').first);
    expect(c.planning.keys, ['${cleJour(DateTime.now())}-midi']);
    await _toucher(t, find.text('Ajouter une note'));
    await t.enterText(find.byType(TextField), 'Parfait');
    await _toucher(t, find.text('Enregistrer'));
    expect(find.text('Parfait'), findsOneWidget);
    await _capture(t, '07_fiche_bas');
    await _toucher(t, find.byTooltip('Supprimer'));
    await _toucher(t, find.text('Mettre à la corbeille'));
    expect(c.recettes, isEmpty);
    await t.pump(const Duration(seconds: 6));
    await t.pumpAndSettle();
    await _toucher(t, find.text('Corbeille (1)'));
    await _capture(t, '08_corbeille');
    await _toucher(t, find.text('Restaurer'));
    expect(c.recettes, hasLength(1));
  });

  testWidgets('étape par étape avec minuteur', (t) async {
    final c = await _lancer(t);
    c.enregistrer(_gratin);
    await t.pumpAndSettle();
    await _toucher(t, find.text(_gratin.titre));
    await _toucher(t, find.text('Étape par étape'));
    expect(find.text('Étape 1 / 3'), findsOneWidget);
    await t.drag(find.byType(PageView), const Offset(-300, 0));
    await t.pumpAndSettle();
    expect(find.text('Étape 2 / 3'), findsOneWidget);
    await t.tap(find.text('Minuteur 1 h 15'));
    await t.pump();
    expect(find.text('1:15:00'), findsOneWidget);
    await _capture(t, '09_cuisine');
    await t.tap(find.text('+1'));
    await t.pump();
    expect(find.text('1:16:00'), findsOneWidget);
    await t.tap(find.byIcon(Icons.close).last);
    await t.pump();
    expect(Minuteurs.instance.actifs, isEmpty);
    await t.tap(find.text('Suivante'));
    await t.pumpAndSettle();
    await t.tap(find.text("C'est prêt !"));
    await t.pumpAndSettle();
    expect(c.recettes.single.cuisinee, hasLength(1));
  });

  testWidgets('courses : ajout, doublon, rayon corrigé, panier', (t) async {
    final c = await _lancer(t);
    await t.tap(find.text('Courses'));
    await t.pumpAndSettle();
    final champ = find.widgetWithText(TextField, 'Article (ex. farine, 10 œufs)');
    for (final a in ['250 g de farine', '100 g de farine', '10 œufs', '2 poireaux']) {
      await t.enterText(champ, a);
      await _toucher(t, find.text('Ajouter'));
    }
    expect(find.text('350 g'), findsOneWidget);
    await _capture(t, '10_courses');
    await _toucher(t, find.text('350 g'));
    await _capture(t, '11_article');
    await _toucher(t, find.text('Épicerie sucrée').last);
    await _toucher(t, find.text('Maison').last);
    await _toucher(t, find.text('Enregistrer'));
    expect(c.articles.first.rayon, 'ma');
    await _toucher(t, find.text('Farine'));
    expect(find.text('Dans le panier'), findsOneWidget);
    await _toucher(t, find.text('Vider les cochés'));
    expect(c.articles, hasLength(2));
    await _toucher(t, find.text('Annuler'));
    expect(c.articles, hasLength(3));
  });

  testWidgets('planning : note libre et changement de semaine', (t) async {
    final c = await _lancer(t);
    c.enregistrer(_gratin);
    await t.pumpAndSettle();
    await t.tap(find.text('Planning'));
    await t.pumpAndSettle();
    await _toucher(t, find.text('+ Choisir').first);
    await t.enterText(find.byType(TextField).last, 'Restes');
    await t.pumpAndSettle();
    await _capture(t, '12_choix_repas');
    await _toucher(t, find.text('Noter simplement « Restes »'));
    expect(find.text('Restes'), findsOneWidget);
    await _capture(t, '13_planning');
    await _toucher(t, find.byTooltip('Semaine suivante'));
    expect(find.text('Restes'), findsNothing);
    expect(find.text('Semaine prochaine'), findsOneWidget);
  });

  testWidgets('appareil en mode sombre et grand écran', (t) async {
    final c = await _lancer(t, taille: const Size(1200, 800), sombre: true);
    c.enregistrer(_gratin);
    await t.pumpAndSettle();
    await _toucher(t, find.text(_gratin.titre));
    await _capture(t, '14_sombre_large');
  });

  testWidgets('trier et filtrer', (t) async {
    final c = await _lancer(t);
    c
      ..enregistrer(_gratin)
      ..enregistrer(const Recette(titre: 'Mousse', categorie: 'Dessert', preparation: 15, etiquettes: ['famille']))
      ..enregistrer(const Recette(titre: 'Olives', categorie: 'Apéritif'));
    await t.pumpAndSettle();
    await _toucher(t, find.byTooltip('Trier et filtrer'));
    await _toucher(t, find.text('20 min max'));
    await _capture(t, '15_filtres');
    await _toucher(t, find.text('Voir 1 recette'));
    expect(find.text('Mousse'), findsOneWidget);
    expect(find.text(_gratin.titre), findsNothing);
    await _toucher(t, find.byTooltip('Trier et filtrer'));
    await _toucher(t, find.text('Tout effacer'));
    await _toucher(t, find.text('Apéritif'));
    await _toucher(t, find.text('Voir 1 recette'));
    expect(find.text('Olives'), findsOneWidget);
    await _toucher(t, find.text('Dessert'));
    expect(find.text('Mousse'), findsOneWidget);
  });

  testWidgets('gros caractères : rien ne déborde', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = await _lancer(t);
    c.enregistrer(_gratin);
    c.ajouterArticles(const [Article(nom: 'pommes de terre à chair ferme', quantite: 1250, unite: 'g', origine: 'Gratin')]);
    await t.pumpAndSettle();
    await _toucher(t, find.byTooltip('Trier et filtrer'));
    await _toucher(t, find.textContaining('Voir'));
    await _toucher(t, find.text(_gratin.titre));
    await _capture(t, '16_gros_fiche');
    await _toucher(t, find.text('Planifier'));
    await _capture(t, '17_gros_planifier');
    await _toucher(t, find.text('Fermer'));
    await _toucher(t, find.text('Étape par étape'));
    await _toucher(t, find.text('Suivante'));
    await _capture(t, '18_gros_cuisine');
    await _toucher(t, find.byType(CloseButton));
    await _toucher(t, find.byTooltip('Modifier'));
    await _toucher(t, find.byType(CloseButton));
    await _toucher(t, find.byType(BackButton));
    await _toucher(t, find.text('Planning'));
    await _capture(t, '19_gros_planning');
    await _toucher(t, find.text('Courses'));
    await _capture(t, '20_gros_courses');
    await _toucher(t, find.textContaining('1250 g'));
    await _capture(t, '21_gros_article');
  });
}
