import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../logique/dates.dart';
import '../logique/modeles.dart';
import 'depot.dart';
import 'photos.dart';

/// Le format est celui du carnet d'origine (page Claude) : ses fichiers se
/// restaurent ici, et inversement.
const _application = 'recettes-des-coulons';

final _idValide = RegExp(r'^[A-Za-z0-9_\-~:@+][A-Za-z0-9_\-.~:@+]{0,149}$');

String nomFichierSauvegarde() => 'Recettes des Coulons - sauvegarde ${cleJour(DateTime.now())}.json';

/// Fabrique le fichier : recettes et photos, planning et journal.
/// La corbeille et la liste de courses n'y sont pas.
Future<Uint8List> creerSauvegarde(Depot depot) async {
  final lots = await Future.wait([
    depot.lireTout(Collections.recettes),
    depot.lireTout(Collections.photos),
    depot.lireTout(Collections.planning),
    depot.lireTout(Collections.journal),
  ]);
  final photos = {for (final d in lots[1]) d.id: d.champs['photo']};
  final actives = lots[0].where((d) => Recette.lire(d.id, d.champs).supprimeeLe == 0);
  return utf8.encode(jsonEncode({
    'app': _application,
    'version': 1,
    'date': DateTime.now().toIso8601String(),
    'recipes': [
      for (final d in actives)
        {
          ...d.champs,
          'id': d.id,
          'photo': photos[d.id] ?? '',
        }..removeWhere((k, _) => k == 'thumb' || k == 'hasPhoto'),
    ],
    'plan': {for (final d in lots[2]) d.id: d.champs},
    'journal': [for (final d in lots[3]) {...d.champs, 'id': d.id}],
  }));
}

/// Contenu d'un fichier de sauvegarde, vérifié mais pas encore restauré.
class Sauvegarde {
  Sauvegarde._(this.date, this._recettes, this._planning, this._journal);

  /// Lit un fichier. Lève [FormatException] si ce n'est pas une sauvegarde.
  factory Sauvegarde.lire(Uint8List octets) {
    final Object? d = jsonDecode(utf8.decode(octets));
    if (d is! Map<String, dynamic> || d['app'] != _application || d['recipes'] is! List) {
      throw const FormatException('Pas une sauvegarde du carnet');
    }
    bool valide(Object? e) => e is Map<String, dynamic> && _idValide.hasMatch('${e['id']}');
    final plan = d['plan'], journal = d['journal'];
    return Sauvegarde._(
      DateTime.tryParse('${d['date']}'),
      [
        for (final r in d['recipes'] as List)
          if (valide(r) && '${(r as Map)['title'] ?? ''}'.trim().isNotEmpty) r as Map<String, dynamic>,
      ],
      {
        if (plan is Map<String, dynamic>)
          for (final e in plan.entries)
            if (formatRepas.hasMatch(e.key) && e.value is Map<String, dynamic>)
              e.key: e.value as Map<String, dynamic>,
      },
      [
        if (journal is List)
          for (final n in journal)
            if (valide(n)) n as Map<String, dynamic>,
      ],
    );
  }

  final DateTime? date;
  final List<Map<String, dynamic>> _recettes;
  final Map<String, Map<String, dynamic>> _planning;
  final List<Map<String, dynamic>> _journal;

  int get nombreRecettes => _recettes.length;

  /// Remet le contenu dans le carnet.
  ///
  /// Une recette déjà présente est remplacée par celle du fichier ; un repas
  /// ou une note déjà présents sont gardés tels quels. Rien n'est supprimé.
  /// Avec [garderExistantes], les recettes déjà présentes sont gardées aussi.
  Future<void> restaurer(Depot depot, {bool garderExistantes = false}) async {
    final presentes = {
      if (garderExistantes)
        for (final d in await depot.lireTout(Collections.recettes)) d.id,
    };
    final repasPresents = {for (final d in await depot.lireTout(Collections.planning)) d.id};
    final notesPresentes = {for (final d in await depot.lireTout(Collections.journal)) d.id};
    final titres = <String, String>{};

    for (final brut in _recettes) {
      final id = '${brut['id']}';
      final r = Recette.lire(id, brut);
      titres[id] = r.titre;
      if (presentes.contains(id)) continue;
      final photo = await _photo(brut['photo']);
      depot.poser(Collections.recettes, id, {
        ...r.tousLesChamps(),
        'deleted': 0,
        'thumb': photo?.vignette ?? '',
        'hasPhoto': photo != null,
      });
      if (photo != null) {
        depot.poser(Collections.photos, id, {'photo': photo.grande});
      } else {
        depot.supprimer(Collections.photos, id);
      }
    }
    for (final e in _planning.entries) {
      if (repasPresents.contains(e.key)) continue;
      final lu = Repas.lire(e.value);
      final texte = lu.texte.isEmpty ? titres[lu.recetteId] ?? '' : lu.texte;
      depot.poser(Collections.planning, e.key,
          Repas(recetteId: lu.recetteId, texte: texte).champs(e.key));
    }
    for (final brut in _journal) {
      final id = '${brut['id']}';
      if (notesPresentes.contains(id)) continue;
      final n = NoteJournal.lire(id, brut);
      depot.poser(Collections.journal, id, {
        ...n.champs(),
        'date': formatJour.hasMatch(n.date) ? n.date : cleJour(DateTime.now()),
        'photo': (await _photo(n.photo, cote: 800))?.grande ?? '',
      });
    }
  }

  static Future<PhotoPrete?> _photo(Object? donnees, {int cote = 1100}) async {
    final octets = donnees is String ? octetsPhoto(donnees) : null;
    if (octets == null) return null;
    try {
      return await preparerPhoto(octets, cote: cote);
    } on FormatException {
      return null;
    }
  }
}
