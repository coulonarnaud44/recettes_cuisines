import 'package:flutter/material.dart';

import '../composants/communs.dart';
import '../composants/envoi.dart';
import '../composants/photo_plein_ecran.dart';
import '../donnees/carnet.dart';
import '../logique/dates.dart';
import '../logique/modeles.dart';
import '../logique/partage.dart';
import '../logique/quantites.dart';
import '../logique/texte.dart';
import '../theme.dart';
import 'cuisine.dart';
import 'formulaire.dart';
import 'journal.dart';
import 'planning.dart';

/// Fiche d'une recette.
class Fiche extends StatefulWidget {
  const Fiche(this.id, {super.key});
  final String id;

  @override
  State<Fiche> createState() => _FicheState();
}

class _FicheState extends State<Fiche> {
  int? _parts;
  final _ingredientsCoches = <int>{};
  final _etapesCochees = <int>{};
  String _photo = '';
  String? _vignetteChargee;

  Carnet get _carnet => CarnetScope.of(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // La vignette change avec la photo : elle dit quand recharger la grande
    final r = _carnet.recette(widget.id);
    if (r == null || r.vignette == _vignetteChargee) return;
    _vignetteChargee = r.vignette;
    _photo = '';
    if (r.aPhoto) _chargerPhoto(r.vignette);
  }

  Future<void> _chargerPhoto(String vignette) async {
    try {
      final photo = await _carnet.photoDe(widget.id);
      if (mounted && vignette == _vignetteChargee) setState(() => _photo = photo);
    } on Object catch (e) {
      debugPrint('Photo non chargée : $e'); // sans réseau : la vignette suffit
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    final r = _carnet.recette(widget.id);
    if (r == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Indication("Cette recette n'est plus dans le carnet.", centre: true)),
      );
    }
    final parts = _parts ?? r.parts;
    final facteur = r.parts > 0 ? parts / r.parts : 1.0;
    return Scaffold(
      appBar: AppBar(actions: [
        IconButton(
          tooltip: 'Envoyer la recette',
          icon: const Icon(Icons.share_outlined),
          onPressed: () => envoyer(texteRecette(r, facteur: facteur, parts: parts), sujet: r.titre),
        ),
        IconButton(
          tooltip: 'Modifier',
          icon: const Icon(Icons.edit_outlined),
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Formulaire(recette: r, photo: _photo)));
            // Les lignes ont pu changer de place
            if (mounted) {
              setState(() {
                _parts = null;
                _ingredientsCoches.clear();
                _etapesCochees.clear();
              });
            }
          },
        ),
        IconButton(
          tooltip: 'Supprimer',
          icon: Icon(Icons.delete_outline, color: t.rouge),
          onPressed: () => _supprimer(r),
        ),
      ]),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        child: Colonne(
          child: Papier(
            marge: const EdgeInsets.fromLTRB(18, 20, 18, 26),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (r.aPhoto || r.vignette.isNotEmpty) _cadrePhoto(r),
              _entete(r, t),
              const SizedBox(height: 16),
              _chiffres(r, parts, t),
              _noteEtCompteur(r, t),
              const SizedBox(height: 10),
              _actions(r, facteur),
              if (r.ingredients.isNotEmpty) ..._ingredients(r, parts, facteur, t),
              if (r.etapes.isNotEmpty) ..._etapes(r, t),
              if (r.mot.isNotEmpty) ...[
                _titre('Le mot de la cuisinière', t),
                Text(r.mot, style: plume(23, t.bleu).copyWith(height: 1.3)),
              ],
              _titre('Notre journal', t),
              JournalRecette(r.id),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _titre(String texte, Teintes t) =>
      Padding(padding: const EdgeInsets.only(top: 26, bottom: 6), child: Text(texte, style: plume(31, t.rouge)));

  Widget _cadrePhoto(Recette r) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 20),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Polaroid(
              child: GestureDetector(
                onTap: () => voirPhoto(context, _photo.isEmpty ? r.vignette : _photo),
                child: AspectRatio(
                    aspectRatio: 4 / 3, child: PhotoCarnet(_photo.isEmpty ? r.vignette : _photo)),
              ),
            ),
          ),
        ),
      );

  Widget _entete(Recette r, Teintes t) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(r.categorie, style: corps(15, t.rouge).copyWith(fontStyle: FontStyle.italic)),
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(r.titre, style: plume(40, t.bleu))),
          IconButton(
            tooltip: r.favori ? 'Retirer des favoris' : 'Ajouter aux favoris',
            iconSize: 28,
            color: t.rouge,
            icon: Icon(r.favori ? Icons.favorite : Icons.favorite_border),
            onPressed: () => _carnet.basculerFavori(r),
          ),
        ]),
        if (r.etiquettes.isNotEmpty)
          Wrap(spacing: 10, children: [for (final e in r.etiquettes) Text('#$e', style: corps(13, t.discret))]),
      ]);

  Widget _chiffres(Recette r, int parts, Teintes t) {
    Widget colonne(String nom, Widget valeur) => Expanded(
          child: Column(children: [
            UneLigne(nom, style: corps(12.5, t.discret)),
            SizedBox(height: 40, child: Center(child: FittedBox(child: valeur))),
          ]),
        );
    Widget nombre(String s) => Text(s.isEmpty ? '–' : s, style: plume(25, t.encre));
    return Row(children: [
      colonne('Préparation', nombre(duree(r.preparation))),
      colonne('Cuisson', nombre(duree(r.cuisson))),
      colonne(
        'Parts',
        r.parts == 0
            ? nombre('')
            : Row(children: [
                IconButton(
                  tooltip: 'Moins de parts',
                  icon: const Icon(Icons.remove_circle_outline),
                  onPressed: parts > 1 ? () => setState(() => _parts = parts - 1) : null,
                ),
                nombre('$parts'),
                IconButton(
                  tooltip: 'Plus de parts',
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: parts < 999 ? () => setState(() => _parts = parts + 1) : null,
                ),
              ]),
      ),
    ]);
  }

  Widget _noteEtCompteur(Recette r, Teintes t) => Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
        for (var n = 1; n <= 5; n++)
          IconButton(
            tooltip: '$n sur 5',
            visualDensity: VisualDensity.compact,
            color: Teintes.or,
            icon: Icon(n <= r.note ? Icons.star : Icons.star_border),
            onPressed: () => _carnet.noter(r, n),
          ),
        const SizedBox(width: 6),
        Text(
          r.cuisinee.isEmpty
              ? 'Pas encore cuisinée'
              : 'Cuisinée ${r.cuisinee.length} fois, dernière le ${jourCourt(r.cuisinee.first)}',
          style: corps(14, t.discret),
        ),
      ]);

  Widget _actions(Recette r, double facteur) {
    Widget tuile(IconData icone, String texte, VoidCallback action) => Expanded(
          child: OutlinedButton(
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10)),
            onPressed: action,
            child: Column(children: [
              Icon(icone, size: 21),
              const SizedBox(height: 4),
              Text(texte, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
            ]),
          ),
        );
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (r.etapes.isNotEmpty) ...[
        FilledButton.icon(
          onPressed: () => Navigator.push(
              context, MaterialPageRoute<void>(builder: (_) => ModeCuisine(r.id, facteur: facteur))),
          icon: const Icon(Icons.play_arrow),
          label: const Text('Étape par étape'),
        ),
        const SizedBox(height: 8),
      ],
      IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          tuile(Icons.shopping_cart_outlined, 'Aux courses', () {
            final b = _carnet.ajouterRecetteAuxCourses(r, facteur);
            b.articles == 0
                ? annoncer("Cette recette n'a pas d'ingrédients.")
                : annoncer('${pluriel(b.articles, 'article ajouté')} aux courses',
                    action: 'Annuler', surAction: b.annuler);
          }),
          const SizedBox(width: 8),
          tuile(Icons.calendar_month_outlined, 'Planifier', () => choisirCreneau(context, r)),
          const SizedBox(width: 8),
          tuile(Icons.check, "Cuisinée aujourd'hui", () => noterCuisinee(_carnet, r)),
        ]),
      ),
    ]);
  }

  List<Widget> _ingredients(Recette r, int parts, double facteur, Teintes t) => [
        _titre('Ingrédients', t),
        for (final (i, l) in r.ingredients.indexed) _ligneIngredient(i, ajuster(l, facteur), t),
        if (facteur != 1)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('Quantités ajustées pour ${pluriel(parts, 'part')}.', style: corps(14, t.discret)),
          ),
      ];

  void _basculer(Set<int> coches, int i) => setState(() => coches.contains(i) ? coches.remove(i) : coches.add(i));

  Widget _ligneIngredient(int i, ({String quantite, String reste}) l, Teintes t) {
    final fait = _ingredientsCoches.contains(i);
    final style = _style(fait, t);
    return MergeSemantics(
      child: InkWell(
        onTap: () => _basculer(_ingredientsCoches, i),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Checkbox(value: fait, onChanged: (_) => _basculer(_ingredientsCoches, i)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: l.quantite,
                      style: fait ? null : corps(16, t.bleu, graisse: 700)),
                  TextSpan(text: l.reste),
                ]),
                style: style,
              ),
            ),
          ),
        ]),
      ),
    );
  }

  TextStyle _style(bool fait, Teintes t) => corps(16, fait ? t.discret : t.encre)
      .copyWith(decoration: fait ? TextDecoration.lineThrough : null);

  List<Widget> _etapes(Recette r, Teintes t) => [
        _titre('Préparation', t),
        for (final (i, e) in r.etapes.indexed)
          Semantics(
            checked: _etapesCochees.contains(i),
            child: InkWell(
              onTap: () => _basculer(_etapesCochees, i),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: t.rouge,
                    child: _etapesCochees.contains(i)
                        ? Icon(Icons.check, size: 16, color: t.papier)
                        : CircleAvatar(
                            radius: 12.5,
                            backgroundColor: t.papier,
                            child: Text('${i + 1}', style: corps(14, t.rouge, graisse: 600).copyWith(height: 1)),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(e, style: _style(_etapesCochees.contains(i), t))),
                ]),
              ),
            ),
          ),
      ];

  Future<void> _supprimer(Recette r) async {
    final carnet = _carnet;
    if (!await confirmer(context,
        titre: 'Mettre à la corbeille ?',
        texte: "La recette reste $joursCorbeille jours dans la corbeille, en bas de l'accueil, "
            "le temps de changer d'avis.",
        action: 'Mettre à la corbeille')) {
      return;
    }
    carnet.mettreCorbeille(r);
    if (mounted) Navigator.pop(context);
    annoncer('Recette mise à la corbeille', action: 'Annuler', surAction: () => carnet.restaurer(r));
  }
}

/// Compte le plat comme fait aujourd'hui, avec possibilité d'annuler.
void noterCuisinee(Carnet carnet, Recette r) {
  if (carnet.cuisineeAujourdhui(r)) {
    annoncer('Noté dans le carnet. Bon appétit !',
        action: 'Annuler', surAction: () => carnet.annulerCuisineeAujourdhui(r.id));
  } else {
    annoncer("Déjà notée pour aujourd'hui.");
  }
}
