import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';

import '../logique/courses.dart';
import '../logique/dates.dart';
import '../logique/modeles.dart';
import '../logique/quantites.dart';
import 'depot.dart';
import 'photos.dart';

const joursCorbeille = 30;

/// État du carnet affiché à l'écran, et toutes les actions possibles dessus.
class Carnet extends ChangeNotifier {
  Carnet(this.depot, {this.onErreur}) {
    _abonnements = [
      _suivre(Collections.recettes, _recevoirRecettes),
      _suivre(Collections.courses, (l) {
        articles = [for (final d in l.documents) Article.lire(d.id, d.champs)]
          ..sort((a, b) => a.ajouteLe.compareTo(b.ajouteLe));
      }),
      _suivre(Collections.planning, (l) {
        planning = {
          for (final d in l.documents)
            if (formatRepas.hasMatch(d.id)) d.id: Repas.lire(d.champs),
        };
      }),
      depot.erreurs.listen((m) => onErreur?.call(m)),
    ];
  }

  final Depot depot;
  final void Function(String message)? onErreur;
  late final List<StreamSubscription<Object?>> _abonnements;

  List<Recette> recettes = [];
  List<Recette> corbeille = [];
  List<Article> articles = [];
  Map<String, Repas> planning = {};
  bool charge = false;
  bool _purgeFaite = false;

  StreamSubscription<Lot> _suivre(String collection, void Function(Lot) recevoir) =>
      depot.ecouter(collection).listen((lot) {
        recevoir(lot);
        notifyListeners();
      }, onError: (Object e) {
        debugPrint('Lecture de $collection : $e');
        onErreur?.call("Le carnet partagé n'est pas joignable pour le moment.");
      });

  void _recevoirRecettes(Lot lot) {
    final toutes = [for (final d in lot.documents) Recette.lire(d.id, d.champs)];
    recettes = toutes.where((r) => r.supprimeeLe == 0).toList();
    corbeille = toutes.where((r) => r.supprimeeLe > 0).toList()
      ..sort((a, b) => b.supprimeeLe.compareTo(a.supprimeeLe));
    charge = charge || lot.aJour || toutes.isNotEmpty;
    // La purge attend les données du serveur : une recette vue comme supprimée
    // sur cet appareil a pu être restaurée ailleurs entre-temps
    if (lot.aJour && !_purgeFaite) {
      _purgeFaite = true;
      for (final r in corbeille.where((r) => joursRestants(r) <= 0)) {
        unawaited(effacer(r));
      }
    }
  }

  @override
  void dispose() {
    for (final a in _abonnements) {
      a.cancel();
    }
    super.dispose();
  }

  Recette? recette(String id) {
    for (final r in recettes) {
      if (r.id == id) return r;
    }
    return null;
  }

  // ---------- Recettes ----------

  /// Enregistre une fiche et renvoie son id.
  ///
  /// [photo] remplace la photo actuelle, [retirerPhoto] l'enlève ; sans l'un ni
  /// l'autre la photo ne bouge pas.
  String enregistrer(Recette r, {PhotoPrete? photo, bool retirerPhoto = false}) {
    final id = r.id.isEmpty ? depot.nouvelId() : r.id;
    final champsPhoto = photo != null
        ? {'thumb': photo.vignette, 'hasPhoto': true}
        : retirerPhoto
            ? {'thumb': '', 'hasPhoto': false}
            : const <String, dynamic>{};
    if (photo != null) depot.poser(Collections.photos, id, {'photo': photo.grande});
    if (r.id.isEmpty) {
      depot.poser(Collections.recettes, id, {
        ...r.tousLesChamps(),
        ...champsPhoto,
        'created': DateTime.now().millisecondsSinceEpoch,
      });
    } else {
      depot.modifier(Collections.recettes, id, {...r.champsFiche(), ...champsPhoto});
    }
    if (retirerPhoto && photo == null) depot.supprimer(Collections.photos, id);
    return id;
  }

  Future<String> photoDe(String recetteId) async =>
      (await depot.lire(Collections.photos, recetteId))?['photo'] as String? ?? '';

  void basculerFavori(Recette r) => depot.modifier(Collections.recettes, r.id, {'fav': !r.favori});

  /// Toucher la note déjà donnée l'efface.
  void noter(Recette r, int note) =>
      depot.modifier(Collections.recettes, r.id, {'rating': r.note == note ? 0 : note});

  /// Note le plat comme fait aujourd'hui ; faux s'il l'était déjà.
  bool cuisineeAujourdhui(Recette r) {
    final jour = cleJour(DateTime.now());
    if (r.cuisinee.contains(jour)) return false;
    depot.changerListe(Collections.recettes, r.id, 'cooked', jour, ajouter: true);
    return true;
  }

  void annulerCuisineeAujourdhui(String id) =>
      depot.changerListe(Collections.recettes, id, 'cooked', cleJour(DateTime.now()), ajouter: false);

  // ---------- Corbeille ----------

  int joursRestants(Recette r) =>
      joursCorbeille -
      DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(r.supprimeeLe)).inDays;

  void mettreCorbeille(Recette r) =>
      depot.modifier(Collections.recettes, r.id, {'deleted': DateTime.now().millisecondsSinceEpoch});

  void restaurer(Recette r) => depot.modifier(Collections.recettes, r.id, {'deleted': 0});

  /// Efface définitivement une recette, sa photo et son journal.
  Future<void> effacer(Recette r) async {
    try {
      final notes = await depot.lireTout(Collections.journal, recetteId: r.id);
      for (final n in notes) {
        depot.supprimer(Collections.journal, n.id);
      }
    } on Object catch (e) {
      debugPrint('Journal de ${r.id} non effacé : $e');
      return; // on garde la recette, pour réessayer plus tard
    }
    depot.supprimer(Collections.photos, r.id);
    depot.supprimer(Collections.recettes, r.id);
  }

  // ---------- Journal ----------

  Stream<List<NoteJournal>> journalDe(String recetteId) =>
      depot.ecouter(Collections.journal, recetteId: recetteId).map((lot) =>
          [for (final d in lot.documents) NoteJournal.lire(d.id, d.champs)]..sort((a, b) {
              final parDate = b.date.compareTo(a.date);
              return parDate != 0 ? parDate : b.ajouteLe.compareTo(a.ajouteLe);
            }));

  void ajouterNote(NoteJournal n) => depot.poser(Collections.journal, depot.nouvelId(), n.champs());
  void supprimerNote(String id) => depot.supprimer(Collections.journal, id);

  // ---------- Planning ----------

  void planifier(String cle, {Recette? recette, String texte = ''}) => depot.poser(
      Collections.planning, cle, Repas(recetteId: recette?.id ?? '', texte: recette?.titre ?? texte).champs(cle));

  void retirerRepas(String cle) => depot.supprimer(Collections.planning, cle);
  void remettreRepas(String cle, Repas r) => depot.poser(Collections.planning, cle, r.champs(cle));

  /// Propose un plat pas encore prévu autour du [cle], en privilégiant ceux
  /// qui n'ont pas été cuisinés depuis longtemps.
  Recette? idee(String cle, Random alea) {
    final jour = lireJour(cle.substring(0, 10));
    final prevus = {
      for (final e in planning.entries)
        if (lireJour(e.key.substring(0, 10)).difference(jour).inDays.abs() <= 7) e.value.recetteId,
    };
    var choix = recettes.where((r) => r.categorie == 'Plat' && !prevus.contains(r.id)).toList();
    if (choix.isEmpty) choix = recettes.where((r) => !prevus.contains(r.id)).toList();
    if (choix.isEmpty) return null;
    String derniere(Recette r) => r.cuisinee.isEmpty ? '' : r.cuisinee.first;
    choix.sort((a, b) => derniere(a).compareTo(derniere(b)));
    return choix[alea.nextInt((choix.length / 2).ceil())];
  }

  // ---------- Courses ----------

  /// Ajoute des articles en additionnant les doublons.
  ///
  /// Returns:
  ///   De quoi annuler : les articles créés sont retirés, les quantités
  ///   augmentées reviennent à leur valeur d'avant.
  VoidCallback ajouterArticles(List<Article> ajouts) {
    final base = DateTime.now().millisecondsSinceEpoch;
    final dates = [
      for (final (i, a) in ajouts.indexed)
        Article(nom: a.nom, quantite: a.quantite, unite: a.unite, origine: a.origine, ajouteLe: base + i),
    ];
    final avant = {for (final a in articles) a.id: a};
    final touches = fusionner(articles, dates, depot.nouvelId);
    for (final a in touches) {
      depot.poser(Collections.courses, a.id, a.champs());
    }
    return () {
      for (final a in touches) {
        final ancien = avant[a.id];
        ancien == null ? supprimerArticle(a.id) : remettreArticles([ancien]);
      }
    };
  }

  List<Article> _articlesDe(Recette r, double facteur) => [
        for (final l in r.ingredients)
          if (l.trim().isNotEmpty) _article(ajuster(l, facteur), r.titre),
      ];

  Article _article(({String quantite, String reste}) l, String origine) {
    final a = lireArticle('${l.quantite}${l.reste}');
    return Article(nom: a.nom, quantite: a.quantite, unite: a.unite, origine: origine);
  }

  /// Envoie les ingrédients d'une recette aux courses.
  ({int articles, VoidCallback annuler}) ajouterRecetteAuxCourses(Recette r, double facteur) {
    final a = _articlesDe(r, facteur);
    return (articles: a.length, annuler: ajouterArticles(a));
  }

  /// Envoie les ingrédients d'une semaine aux courses.
  ({int articles, int repas, VoidCallback annuler}) ajouterSemaineAuxCourses(List<DateTime> jours) {
    final ajouts = <Article>[];
    var repas = 0;
    for (final j in jours) {
      for (final moment in const ['midi', 'soir']) {
        final r = recette(planning['${cleJour(j)}-$moment']?.recetteId ?? '');
        if (r == null) continue;
        repas++;
        ajouts.addAll(_articlesDe(r, 1));
      }
    }
    return (articles: ajouts.length, repas: repas, annuler: ajouterArticles(ajouts));
  }

  void cocher(Article a, bool coche) => depot.modifier(Collections.courses, a.id, {'done': coche});

  void modifierArticle(String id, {required String nom, double? quantite, required String unite, required String rayon}) =>
      depot.modifier(Collections.courses, id, {
        't': nom,
        'qty': quantite,
        'unit': unite,
        // Le rayon deviné n'est pas enregistré : il suivra un changement de nom
        'aisle': rayon == devinerRayon(nom) ? '' : rayon,
      });

  void supprimerArticle(String id) => depot.supprimer(Collections.courses, id);

  /// Retire les articles cochés et les renvoie, pour pouvoir annuler.
  List<Article> viderCoches() {
    final coches = articles.where((a) => a.coche).toList();
    for (final a in coches) {
      supprimerArticle(a.id);
    }
    return coches;
  }

  void remettreArticles(List<Article> liste) {
    for (final a in liste) {
      depot.poser(Collections.courses, a.id, a.champs());
    }
  }
}

/// Donne accès au carnet dans tous les écrans : `CarnetScope.of(context)`.
class CarnetScope extends InheritedNotifier<Carnet> {
  const CarnetScope({super.key, required Carnet carnet, required super.child}) : super(notifier: carnet);

  static Carnet of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CarnetScope>()!.notifier!;
}
