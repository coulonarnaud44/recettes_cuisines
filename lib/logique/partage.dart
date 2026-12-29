import 'dates.dart';
import 'modeles.dart';
import 'quantites.dart';

/// Recette en texte simple, à envoyer par message.
String texteRecette(Recette r, {double facteur = 1, int? parts}) {
  final entete = [
    if (r.preparation > 0) 'Préparation : ${duree(r.preparation)}',
    if (r.cuisson > 0) 'Cuisson : ${duree(r.cuisson)}',
    if ((parts ?? r.parts) > 0) 'Pour ${parts ?? r.parts} ${(parts ?? r.parts) > 1 ? 'personnes' : 'personne'}',
  ];
  return [
    r.titre,
    if (entete.isNotEmpty) entete.join('\n'),
    if (r.ingredients.isNotEmpty)
      [
        'Ingrédients',
        for (final l in r.ingredients)
          if (ajuster(l, facteur) case final a) '- ${a.quantite}${a.reste}',
      ].join('\n'),
    if (r.etapes.isNotEmpty)
      ['Préparation', for (final (i, e) in r.etapes.indexed) '${i + 1}. $e'].join('\n'),
    if (r.mot.isNotEmpty) 'Astuce\n${r.mot}',
  ].join('\n\n');
}
