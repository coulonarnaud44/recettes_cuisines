import 'modeles.dart';
import 'quantites.dart';
import 'texte.dart';

RegExp _re(String motif) => RegExp(motif, caseSensitive: false);

final _titreIngredients = _re(r'^ingr[ée]dients?(\s+pour.*|\s*\(.*\))?$');
final _titreEtapes = _re(r'^(pr[ée]paration|[ée]tapes|instructions|la recette|r[ée]alisation|d[ée]roul[ée]|m[ée]thode)( de la recette)?$');
final _ustensiles = _re(r'^(ustensiles|mat[ée]riel)');
final _fin = _re(r"^(\d+\s+commentaires?|informations nutritionnelles|valeurs nutritionnelles|[ée]tiquettes de la publication|laisser un commentaire|j['’]aime voir|commentaires?|avis|vous aimerez|recettes? similaires|à découvrir|partager|imprimer|bon app[ée]tit|la recette en bref|qu['’]est-ce qu['’]on mange|questions fr[ée]quentes|plus de recettes|donnez votre avis)");
final _parasite = _re(r'^(ajouter à la liste de courses|imprimer|cuisiner maintenant|afficher le prix|basket icon|en cliquant sur les liens|la suite après cette publicit|publicit[ée]$|sponsoris[ée]$|\+ ?\d+$|×$|[-+]$)');
final _pasUnTitre = _re(r"\d+\s*(min|h\b)|\d[.,]?\d*/5|commentaires|avis|^(temps|pr[ée]paration|cuisson|repos|difficult|tr[eè]s facile|facile|moyenne|difficile|bon march[ée]|co[uû]t|note|accueil|aller au contenu|recherche|facebook|instagram|pinterest|e-mail|marmiton|recettes?$|pour \d|\d+\s*(personnes?|parts?|pers))");
final _nbParts = _re(r'(\d+)\s*(personnes?|parts?|portions?|pers\b)');
final _quantiteSeule = _re(r'^(\d+([.,]\d+)?|\d+/\d+|[½¼¾])\s*(g|kg|mg|cl|ml|dl|l|c\.? ?à ?(soupe|café|s|c)\.?|cuill[eè]res?( à (soupe|café))?|pinc[ée]es?|sachets?|tranches?|gousses?|bottes?|verres?|bo[iî]tes?|paquets?|brins?|feuilles?|morceaux?|zestes?)?\.?$');
final _numeroEtape = _re(r'^[ée]tape\s*\d+\s*:?$');
final _astuce = _re(r"^(note de l['’]auteur|notes?|astuces?|conseils?)\s*:?$");
final _puce = RegExp(r'^[-•*·]\s*');
final _verbe = _re(r'^(pr[ée]chauff|m[ée]lang|ajout|fai(re|tes)|mett|vers|coup|[ée]pluch|cui(re|sez)|laiss|battre|battez|incorpor|dispos|serv|enfourn|chauff|[ée]goutt|sal(er|ez)|lav(er|ez)|dans (un|une|le|la)|[ée]tal|beurr|port(er|ez)|retir|d[ée]coup|r[ée]serv|pendant|sortir|sortez|rouler|saupoudr|fouett|mix(er|ez))');

/// « oeuf » s'écrit « œuf » : sans cela, la recherche et le tri les séparent.
String corrigerOe(String s) => s.replaceAll(RegExp(r'\boeuf'), 'œuf').replaceAll(RegExp(r'\bOeuf'), 'Œuf');
String _sansDeuxPoints(String s) => s.replaceFirst(RegExp(r'\s*[:：]\s*$'), '').trim();
String _sansGuillemets(String s) => s.replaceAll(RegExp(r'^[«"“]\s*|\s*[»"”]$'), '');

int _minutes(String s) {
  final h = _re(r'(\d+)\s*h(?:eures?)?\s*(\d+)?').firstMatch(s);
  if (h != null) return int.parse(h[1]!) * 60 + int.parse(h[2] ?? '0');
  final m = _re(r'(\d+)\s*(min|mn)').firstMatch(s);
  return m == null ? 0 : int.parse(m[1]!);
}

/// Remplit une fiche à partir d'un texte copié (Marmiton, blog) ou lu sur une photo.
///
/// Args:
///   texte: le texte brut.
///   depuisPhoto: vrai pour un texte lu sur une photo ; les phrases coupées en
///     fin de ligne sont alors recollées.
///
/// Returns:
///   La recette à relire, ou null si rien n'y ressemble.
Recette? decouperRecette(String texte, {bool depuisPhoto = false}) {
  // Les lignes vides sont gardées : elles séparent les étapes sur certains sites
  final brutes = texte.split(RegExp(r'\r?\n')).map((l) => l.replaceAll('\u00a0', ' ').trim()).toList();
  final lignes = brutes.where((l) => l.isNotEmpty).toList();
  if (lignes.isEmpty) return null;

  final iIng = lignes.indexWhere((l) => _titreIngredients.hasMatch(_sansDeuxPoints(l)));
  final iEta = lignes.indexWhere((l) => _titreEtapes.hasMatch(_sansDeuxPoints(l)), iIng + 1);

  final temps = _temps(lignes);
  List<String> ingredients, etapes;
  var mot = '';
  int? parts = temps.parts;
  if (iIng < 0 && iEta < 0) {
    final r = _sansTitres(lignes, depuisPhoto);
    ingredients = r.ingredients;
    etapes = r.etapes;
    if (ingredients.isEmpty) return null;
  } else {
    ingredients = [];
    etapes = [];
    if (iIng >= 0) {
      final r = _lireIngredients(lignes, iIng, iEta);
      ingredients = r.lignes;
      parts = r.parts ?? parts;
      if (iEta < 0) {
        // « Ingrédients » sans titre « Préparation » : les phrases qui suivent
        // sont les étapes
        final debut = ingredients.indexWhere((l) => lireQuantite(l) == null && _estPhrase(l));
        if (debut >= 0) {
          etapes = _recoller(ingredients.sublist(debut), depuisPhoto);
          ingredients = ingredients.sublist(0, debut);
        }
      }
    }
    if (iEta >= 0) {
      final r = _lireEtapes(brutes, iEta, depuisPhoto);
      etapes = r.etapes;
      mot = r.mot;
    }
  }
  if (ingredients.isEmpty && etapes.isEmpty) return null;

  final entete = lignes.sublist(0, iIng >= 0 ? iIng : (iEta >= 0 ? iEta : lignes.length));
  final titre = _trouverTitre(entete);
  return Recette(
    titre: titre.length > 120 ? titre.substring(0, 120) : titre,
    categorie: devinerCategorie(titre, ingredients),
    preparation: temps.preparation,
    cuisson: temps.cuisson,
    parts: parts ?? 4,
    ingredients: ingredients,
    etapes: etapes,
    mot: mot,
  );
}

({int preparation, int cuisson, int? parts}) _temps(List<String> lignes) {
  var preparation = 0, cuisson = 0;
  int? parts;
  // La durée est sur la même ligne (« Cuisson : 20 min ») ou sur la suivante
  String valeur(int i, RegExpMatch m) {
    final v = m[1]!.trim();
    if (RegExp(r'\d').hasMatch(v)) return v;
    final suivante = i + 1 < lignes.length ? lignes[i + 1] : '';
    return v.isEmpty && !RegExp(r'[a-zA-Z]{8,}').hasMatch(suivante) ? suivante : '';
  }

  for (var i = 0; i < lignes.length; i++) {
    final l = lignes[i];
    final p = _re(r'^(?:temps de )?pr[ée]paration\s*:?\s*(.*)$').firstMatch(l);
    if (p != null && preparation == 0) preparation = _minutes(valeur(i, p));
    final c = _re(r'^(?:temps de )?cuisson\s*:?\s*(.*)$').firstMatch(l);
    if (c != null && cuisson == 0) cuisson = _minutes(valeur(i, c));
    final n = _nbParts.firstMatch(l);
    if (n != null && parts == null && !_re('nutrition|calorie').hasMatch(l)) {
      parts = int.tryParse(n[1]!);
    }
  }
  return (preparation: preparation, cuisson: cuisson, parts: parts);
}

String _trouverTitre(List<String> entete) {
  // Sur un site, le titre est répété (fil d'Ariane, onglet, page)
  final compte = <String, int>{};
  for (final l in entete) {
    final k = l.replaceFirst(RegExp(r'\s+[-–|].*$'), '').trim();
    if (k.length > 3 && k.length < 90 && !_pasUnTitre.hasMatch(k) && !_parasite.hasMatch(k)) {
      compte[k] = (compte[k] ?? 0) + 1;
    }
  }
  final repetes = compte.keys.where((k) => compte[k]! >= 2 && !RegExp(r'^\d').hasMatch(k)).toList()
    ..sort((a, b) {
      final n = compte[b]!.compareTo(compte[a]!);
      return n != 0 ? n : b.length.compareTo(a.length);
    });
  final titre = repetes.isNotEmpty
      ? repetes.first
      : entete.firstWhere(
          (l) => l.length > 2 && l.length < 90 && !_parasite.hasMatch(l) && !_pasUnTitre.hasMatch(l),
          orElse: () => 'Recette importée',
        );
  final propre = titre.replaceFirst(_re(r'\s*[-|–]\s*marmiton.*$'), '');
  // Titre tout en capitales, courant dans les livres
  return propre == propre.toUpperCase() ? majuscule(propre.toLowerCase()) : propre;
}

({List<String> lignes, int? parts}) _lireIngredients(List<String> lignes, int iIng, int iEta) {
  final brut = lignes
      .sublist(iIng + 1, iEta < 0 ? lignes.length : iEta)
      .takeWhile((l) => !_ustensiles.hasMatch(l) && !_fin.hasMatch(l))
      .where((l) => !_parasite.hasMatch(l))
      .map((l) => l.replaceFirst(_puce, ''))
      .where((l) => l.isNotEmpty)
      .toList();
  final sortie = <String>[];
  int? parts;
  for (var i = 0; i < brut.length; i++) {
    var l = brut[i];
    final suivante = i + 1 < brut.length ? brut[i + 1] : '';
    // Marmiton : « 4 » puis « personnes », ou le nombre seul en tête
    if (RegExp(r'^\d{1,3}$').hasMatch(l) && _re(r'^(personnes?|parts?|portions?|pers\.?)$').hasMatch(suivante)) {
      parts = int.parse(l);
      i++;
      continue;
    }
    if (i == 0 && RegExp(r'^\d{1,3}$').hasMatch(l) && RegExp(r'^\d').hasMatch(suivante)) {
      parts = int.parse(l);
      continue;
    }
    final seulementParts = _re(r'^(pour )?\d+\s*(personnes?|parts?|portions?|pers\.?)$');
    if (seulementParts.hasMatch(l)) continue;
    // Sous-titres « Pour la pâte », « Option … »
    if (_re(r"^(pour (la|le|les|l['’]) ?|option )").hasMatch(l) && l.length < 30 && lireQuantite(l) == null) {
      continue;
    }
    // Quantité et ingrédient sur deux lignes
    if (_quantiteSeule.hasMatch(l) && suivante.isNotEmpty) {
      l = '$l $suivante';
      i++;
    }
    sortie.add(corrigerOe(l));
  }
  return (lignes: sortie, parts: parts);
}

({List<String> etapes, String mot}) _lireEtapes(List<String> brutes, int iEta, bool depuisPhoto) {
  // Retrouve la position du titre « Préparation » dans les lignes d'origine
  var vues = -1, debut = 0;
  for (var i = 0; i < brutes.length; i++) {
    if (brutes[i].isNotEmpty && ++vues == iEta) {
      debut = i + 1;
      break;
    }
  }
  final section = <String>[];
  for (final l in brutes.skip(debut)) {
    if (_fin.hasMatch(l) || _ustensiles.hasMatch(l)) break;
    section.add(l);
  }
  final numerotees = section.any(_numeroEtape.hasMatch);
  final mots = <String>[];
  final blocs = <List<String>>[];
  List<String>? bloc;
  var dansAstuce = false;
  void fermer() {
    if (bloc != null && bloc!.isNotEmpty) blocs.add(bloc!);
    bloc = null;
  }

  final suite = <String>[];
  for (final l in section) {
    if (_astuce.hasMatch(l)) {
      fermer();
      dansAstuce = true;
      continue;
    }
    if (dansAstuce && !_numeroEtape.hasMatch(l)) {
      if (l.isNotEmpty) mots.add(_sansGuillemets(l));
      continue;
    }
    dansAstuce = false;
    if (_parasite.hasMatch(l)) continue;
    // Rappel des temps en tête de section
    if (_re(r'^(temps total|pr[ée]paration|cuisson|repos)\s*:').hasMatch(l)) continue;
    if (blocs.isEmpty && bloc == null && suite.isEmpty && _re(r'^(\d+\s*(h|min)\b|-$)').hasMatch(l)) continue;
    if (!numerotees) {
      if (l.isNotEmpty) suite.add(l);
      continue;
    }
    if (_numeroEtape.hasMatch(l)) {
      fermer();
      bloc = [];
    } else if (l.isEmpty) {
      if (bloc?.isNotEmpty ?? false) fermer();
    } else {
      bloc?.add(l);
    }
  }
  fermer();
  if (!numerotees) return (etapes: _recoller(suite, depuisPhoto), mot: mots.join('\n'));

  final etapes = <String>[];
  for (final b in blocs) {
    // Entre « Étape 1 » et le texte, Marmiton glisse des noms d'ingrédients
    // seuls : on les retire
    final garde = [
      for (var i = 0; i < b.length; i++)
        if (i == b.length - 1 || b[i].length >= 30 || RegExp('[.!?,;:]').hasMatch(b[i])) b[i],
    ];
    final e = majuscule(corrigerOe(garde.join(' ').trim()));
    if (e.length > 2) etapes.add(e);
  }
  return (etapes: etapes, mot: mots.join('\n'));
}

bool _estPhrase(String l) => _verbe.hasMatch(l) || l.length > 60 || (l.length > 35 && l.endsWith('.'));

/// Recolle les lignes d'une même étape.
List<String> _recoller(List<String> lignes, bool depuisPhoto) {
  final blocs = <String>[];
  for (final brute in lignes) {
    final sansPuce = brute.replaceFirst(_puce, '');
    final l = sansPuce.replaceFirst(RegExp(r'^\d{1,2}\s*[.)-]\s*(?=\D)'), '');
    if (l.isEmpty || RegExp(r'^\d{1,2}$').hasMatch(l)) continue;
    final nouvelle = l != brute;
    final suiteDePhrase = RegExp(r'^[a-zà-ÿœ(]').hasMatch(l);
    // Sur une photo, la phrase continue tant qu'il n'y a pas de point
    final phraseOuverte = depuisPhoto && blocs.isNotEmpty && !RegExp(r'[.!?:]$').hasMatch(blocs.last);
    if (blocs.isNotEmpty && !nouvelle && (suiteDePhrase || phraseOuverte)) {
      final cesure = depuisPhoto && RegExp(r'[a-zà-ÿ]-$').hasMatch(blocs.last) && suiteDePhrase;
      blocs.last = cesure
          ? blocs.last.substring(0, blocs.last.length - 1) + l
          : '${blocs.last} $l';
    } else {
      blocs.add(l);
    }
  }
  return blocs.map((b) => majuscule(corrigerOe(b))).where((b) => b.length > 2).toList();
}

/// Texte sans les titres « Ingrédients » et « Préparation » : une ligne qui
/// commence par une quantité est un ingrédient, une phrase est une étape.
({List<String> ingredients, List<String> etapes}) _sansTitres(List<String> lignes, bool depuisPhoto) {
  bool ingredient(String l) {
    final s = l.replaceFirst(_puce, '');
    if (RegExp(r'^\d{1,2}\s*[.)]\s').hasMatch(s) || _re(r'^\d+\s*(min|h\b|personnes?|parts?|pers)').hasMatch(s)) {
      return false;
    }
    return s.length < 70 && lireQuantite(s) != null && RegExp(r'[a-zA-Z]').hasMatch(s);
  }

  final premier = lignes.indexWhere(ingredient);
  if (premier < 0) return (ingredients: const [], etapes: const []);
  final ingredients = <String>[];
  var i = premier;
  for (; i < lignes.length; i++) {
    final l = lignes[i].replaceFirst(_puce, '');
    if (ingredient(l)) {
      ingredients.add(corrigerOe(l));
    } else if (_estPhrase(l) || RegExp(r'^\d{1,2}\s*[.)]\s').hasMatch(l)) {
      break;
    } else {
      ingredients.add(corrigerOe(l)); // « sel, poivre »
    }
  }
  final etapes = lignes.sublist(i).takeWhile((l) => !_fin.hasMatch(l)).toList();
  return (ingredients: ingredients, etapes: _recoller(etapes, depuisPhoto));
}

/// Devine « Dessert », « Entrée » ou « Plat » ; à relire dans la fiche.
String devinerCategorie(String titre, List<String> ingredients) {
  final t = normaliser(titre);
  if (RegExp('gateau|tarte aux? (pomme|fraise|citron|poire|chocolat|framboise|abricot|prune)s?(?![a-z]| de terre)|cake au (chocolat|citron|yaourt)|'
          'mousse au|crepe|biscuit|cookie|dessert|clafoutis|crumble|flan patissier|creme brulee|cannele|canele|madeleine|brownie|'
          'fondant|moelleux|muffin|tiramisu|gaufre|sable')
      .hasMatch(t)) {
    return 'Dessert';
  }
  if (RegExp('soupe|veloute|salade|entree|terrine').hasMatch(t) && !RegExp('ramen|pho|repas').hasMatch(t)) {
    return 'Entrée';
  }
  final sucre = ingredients.any((i) => RegExp('sucre').hasMatch(normaliser(i)));
  final sale = ingredients.any((i) => RegExp(
          'oignon|ail|poulet|boeuf|porc|veau|lardon|jambon|poisson|saumon|poivre|bouillon|crevette|moutarde')
      .hasMatch(normaliser(i)));
  return sucre && !sale ? 'Dessert' : 'Plat';
}
