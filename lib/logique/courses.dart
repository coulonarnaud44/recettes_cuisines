import 'modeles.dart';
import 'quantites.dart';
import 'texte.dart';

const unites = [
  '', 'g', 'kg', 'ml', 'cl', 'l', 'paquet', 'boîte', 'sachet', 'bouteille', 'botte', 'tranche', //
];

const _motsUnites = {
  'g': 'g', 'gr': 'g', 'gramme': 'g', 'grammes': 'g', 'kg': 'kg', 'kilo': 'kg', 'kilos': 'kg', //
  'ml': 'ml', 'cl': 'cl', 'dl': 'dl', 'l': 'l', 'litre': 'l', 'litres': 'l',
  'paquet': 'paquet', 'paquets': 'paquet', 'boite': 'boîte', 'boites': 'boîte',
  'sachet': 'sachet', 'sachets': 'sachet', 'bouteille': 'bouteille', 'bouteilles': 'bouteille',
  'botte': 'botte', 'bottes': 'botte', 'tranche': 'tranche', 'tranches': 'tranche',
};

/// Poids en grammes et volumes en millilitres, pour additionner 1 kg et 250 g.
const _mesures = {
  'g': ('poids', 1.0), 'kg': ('poids', 1000.0), //
  'ml': ('volume', 1.0), 'cl': ('volume', 10.0), 'l': ('volume', 1000.0),
};

/// Rayons dans l'ordre du magasin. Les codes sont ceux du fichier de sauvegarde.
const rayons = {
  'fl': 'Fruits et légumes', 'bou': 'Boulangerie', 'vi': 'Boucherie et poisson', //
  'cr': 'Crèmerie et œufs', 'sal': 'Épicerie salée', 'suc': 'Épicerie sucrée',
  'bo': 'Boissons', 'su': 'Surgelés', 'ma': 'Maison', 'au': 'Autres',
};

/// Le premier motif trouvé gagne : les expressions précises passent avant les
/// mots seuls, sinon « sucre glace » irait aux surgelés et « lait de coco » à
/// la crèmerie.
final _motifs = [
  ('suc', "sucre|lait concentre|beurre de cacahuetes?|pate a tartiner|fleur d'oranger|extrait de"),
  ('sal', "huile|vinaigre|bouillon|cubes?|noix de muscade|sauce|concentre|laits? de coco|cremes? de coco|"
      "pulpe|coulis de tomates?|tomates? (?:pelees?|concassees?|sechees?)|moutarde|herbes de provence|"
      "haricots? rouges?|haricots? blancs?|graines?|fonds? de"),
  ('bo', "jus d[e'] ?(?:orange|pomme|raisin|ananas|fruits?)s?|sirop|eau"),
  ('cr', 'fromages?'),
  ('ma', 'papier|sac poubelle|sacs?|lessive|eponges?|savon|dentifrice|shampo\\w*|essuie\\S*|liquide vaisselle|film|aluminium|alu'),
  ('su', 'surgelee?s?|glaces?|sorbets?|glacons?'),
  ('cr', "laits?|beurre|cremes?|oeufs?|jaunes? d|blancs? d|yaourts?|emmental|parmesan|mozzarella|comte|gruyere|"
      "chevre|feta|ricotta|mascarpone|reblochon|raclette|camembert|roquefort|pates? (?:feuilletee|brisee|sablee|a pizza)s?|tofu"),
  ('vi', "poulet|boeuf|veau|porc|agneau|dinde|canard|jambon|lardons?|saucisses?|saucisson|steaks?|viande|magrets?|chorizo|bacon|"
      "poissons?|saumon|cabillaud|thon frais|crevettes?|moules|lotte|merlu|cuisses?|escalopes?|roti|hachee?|merguez|colin|truite"),
  ('fl', "pommes? de terre|pommes?|carottes?|oignons?|echalotes?|ail|tomates?|salades?|laitue|courgettes?|aubergines?|poivrons?|"
      "champignons?|citrons?|oranges?|bananes?|fraises?|poireaux?|potiron|potimarron|butternut|courges?|epinards?|choux?|chou-fleur|"
      "brocolis?|haricots? verts?|concombres?|avocats?|gingembre|persil|coriandre|basilic|ciboulette|menthe|thym|laurier|romarin|"
      "herbes|fruits?|legumes?|poires?|raisins?|kiwis?|ananas|mangues?|radis|celeri|fenouil|navets?|betteraves?|patates?|"
      "framboises?|myrtilles?|cerises?|abricots?|peches?|prunes?|clementines?|pamplemousses?|melons?|pasteque|mache|roquette|"
      "endives?|artichauts?|asperges?|petits pois|citron"),
  ('bou', 'pains?|baguettes?|brioches?|croissants?'),
  ('suc', "farine|levure|chocolat|cacao|vanille|miel|confiture|amandes?|noisettes?|noix|cafe|the|biscuits?|cereales|maizena|"
      "gelatine|pralin|caramel|compote|speculoos|flocons?|pepites?|bicarbonate"),
  ('sal', "pates?|spaghettis?|tagliatelles|lasagnes?|coquillettes|nouilles|riz|semoule|quinoa|boulgour|sel|poivre|epices?|curry|"
      "cumin|paprika|curcuma|muscade|cannelle|soja|conserve|lentilles?|pois chiches?|thon|olives?|mayonnaise|ketchup|chapelure|"
      "cornichons?|capres|mais|sardines?|anchois|chips"),
  ('bo', 'jus|vin|bieres?|rhum|cidre|soda|champagne|cognac|whisky|porto|limonade|coca'),
].map((m) => (m.$1, RegExp('(?:^|[^a-z])(?:${m.$2})(?:[^a-z]|\$)'))).toList();

/// Devine le rayon d'un article à partir de son nom.
String devinerRayon(String nom) {
  final n = normaliser(nom);
  for (final (code, motif) in _motifs) {
    if (motif.hasMatch(n)) return code;
  }
  return 'au';
}

/// Découpe « 200 g de farine » en nom, quantité et unité.
({String nom, double? quantite, String unite}) lireArticle(String ligne) {
  final q = lireQuantite(ligne);
  if (q == null) return (nom: ligne.trim(), quantite: null, unite: '');
  // Pour une fourchette, on achète le haut
  var valeur = q.max ?? q.valeur;
  var reste = q.reste.trim();
  var unite = '';
  final m = RegExp(r'^([a-zA-Zéèêîôû]+)\.?\s+(.*)$').firstMatch(reste);
  final trouvee = m == null ? null : _motsUnites[normaliser(m[1]!)];
  if (trouvee != null) {
    unite = trouvee;
    reste = m![2]!;
    if (unite == 'dl') {
      valeur *= 10;
      unite = 'cl';
    }
  }
  reste = reste.replaceFirst(RegExp("^(de |d'|d’|des )", caseSensitive: false), '').trim();
  if (reste.isEmpty) return (nom: ligne.trim(), quantite: null, unite: '');
  return (nom: reste, quantite: _arrondi(valeur), unite: unite);
}

double _arrondi(double v) => (v * 1000).round() / 1000;

/// Quantité de [article] exprimée dans [unite], ou null si c'est impossible.
double? _convertir(double quantite, String de, String vers) {
  if (de == vers) return quantite;
  final a = _mesures[de], b = _mesures[vers];
  if (a == null || b == null || a.$1 != b.$1) return null;
  return quantite * a.$2 / b.$2;
}

/// Ajoute des articles à une liste en additionnant les doublons.
///
/// Args:
///   existants: la liste de courses actuelle.
///   ajouts: articles à ajouter ; un id vide désigne un nouvel article.
///   nouvelId: fabrique l'id des articles créés.
///
/// Returns:
///   Les seuls articles créés ou modifiés, à enregistrer.
List<Article> fusionner(
  List<Article> existants,
  List<Article> ajouts,
  String Function() nouvelId,
) {
  final liste = [...existants];
  final touches = <String>{};
  for (final a in ajouts) {
    final i = liste.indexWhere((e) =>
        !e.coche &&
        cleArticle(e.nom) == cleArticle(a.nom) &&
        (e.quantite == null) == (a.quantite == null) &&
        (a.quantite == null || _convertir(a.quantite!, a.unite, e.unite) != null));
    if (i < 0) {
      final cree = a.copie(id: nouvelId());
      liste.add(cree);
      touches.add(cree.id);
      continue;
    }
    final e = liste[i];
    final origines = e.origine.split(', ').where((o) => o.isNotEmpty).toList();
    if (a.origine.isNotEmpty && !origines.contains(a.origine)) origines.add(a.origine);
    liste[i] = e.copie(
      quantite: a.quantite == null
          ? null
          : _arrondi(e.quantite! + _convertir(a.quantite!, a.unite, e.unite)!),
      origine: origines.join(', '),
    );
    touches.add(e.id);
  }
  return liste.where((a) => touches.contains(a.id)).toList();
}

String libelleQuantite(Article a) {
  if (a.quantite == null) return '';
  // Une unité en toutes lettres s'accorde : 2 paquets, mais 2 kg
  final pluriel = a.unite.length > 2 && a.quantite! >= 2 ? 's' : '';
  return '${ecrireNombre(a.quantite!)}${a.unite.isEmpty ? '' : ' ${a.unite}$pluriel'}';
}

String _ligne(Article a) {
  final q = libelleQuantite(a);
  if (q.isEmpty) return '- ${majuscule(a.nom)}';
  if (a.unite.isEmpty) return '- $q ${a.nom}';
  final voyelle = RegExp('^[aeiouyh]').hasMatch(normaliser(a.nom));
  return "- $q ${voyelle ? "d'" : 'de '}${a.nom}";
}

/// Liste à coller dans un message, dans l'ordre des rayons.
String texteListe(List<Article> articles) => [
      for (final code in rayons.keys)
        for (final a in articles)
          if (!a.coche && a.rayonEffectif == code) _ligne(a),
    ].join('\n');

/// Pas des boutons − et + selon l'unité.
double pasQuantite(String unite) => switch (unite) {
      'g' || 'ml' => 50,
      'cl' => 5,
      'kg' || 'l' => 0.5,
      _ => 1,
    };
