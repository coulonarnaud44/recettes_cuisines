import 'dart:math';

import 'package:flutter/material.dart';

import '../composants/communs.dart';
import '../donnees/carnet.dart';
import '../logique/dates.dart';
import '../logique/modeles.dart';
import '../logique/texte.dart';
import '../theme.dart';
import 'fiche.dart';

String _nomMoment(String moment) => moment == 'midi' ? 'Midi' : 'Soir';

/// Planning des repas, du lundi au dimanche, midi et soir.
class EcranPlanning extends StatefulWidget {
  const EcranPlanning({super.key});

  @override
  State<EcranPlanning> createState() => _EcranPlanningState();
}

class _EcranPlanningState extends State<EcranPlanning> {
  int _decalage = 0;

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    final carnet = CarnetScope.of(context);
    final dates = semaine(_decalage);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 18, 16, 28), children: [
      Colonne(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Le planning des repas', style: plume(38, t.rouge)),
          Row(children: [
            IconButton(
              tooltip: 'Semaine précédente',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => setState(() => _decalage--),
            ),
            Expanded(
              child: InkWell(
                onTap: () => setState(() => _decalage = 0),
                child: Text(
                  switch (_decalage) {
                    0 => 'Cette semaine',
                    1 => 'Semaine prochaine',
                    -1 => 'Semaine dernière',
                    _ => 'Semaine du ${jourCourt(cleJour(dates.first))}',
                  },
                  textAlign: TextAlign.center,
                  style: plume(26, t.encre),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Semaine suivante',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => setState(() => _decalage++),
            ),
          ]),
          const SizedBox(height: 6),
          for (final d in dates) _jour(d, carnet, t),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            icon: const Icon(Icons.shopping_cart_outlined),
            label: const Text('Ingrédients de la semaine aux courses', textAlign: TextAlign.center),
            onPressed: () {
              final b = carnet.ajouterSemaineAuxCourses(dates);
              b.articles == 0
                  ? annoncer('Aucune recette planifiée cette semaine.')
                  : annoncer('${pluriel(b.articles, 'article ajouté')} pour ${b.repas} repas',
                      action: 'Annuler', surAction: b.annuler);
            },
          ),
        ]),
      ),
    ]);
  }

  Widget _jour(DateTime d, Carnet carnet, Teintes t) {
    final cle = cleJour(d);
    final aujourdhui = cle == cleJour(DateTime.now());
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Papier(
        nappe: aujourdhui,
        marge: const EdgeInsets.fromLTRB(12, 8, 4, 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Text(jours[d.weekday - 1], style: plume(24, t.vert)),
            const SizedBox(width: 8),
            Flexible(
                child: Text(jourCourt(cle) + (aujourdhui ? " · aujourd'hui" : ''), style: corps(13, t.discret))),
          ]),
          for (final m in const ['midi', 'soir']) _creneau('$cle-$m', m, carnet, t),
        ]),
      ),
    );
  }

  Widget _creneau(String cle, String moment, Carnet carnet, Teintes t) {
    final repas = carnet.planning[cle];
    final recette = carnet.recette(repas?.recetteId ?? '');
    final nom = recette?.titre ?? repas?.texte ?? '';
    return Row(children: [
      SizedBox(width: 46, child: Text(_nomMoment(moment), style: corps(13, t.discret))),
      Expanded(
        child: InkWell(
          onTap: () => recette != null
              ? Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Fiche(recette.id)))
              : choisirRepas(context, cle),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Align(
              alignment: Alignment.centerLeft,
              child: nom.isEmpty
                  ? Text('+ Choisir', style: corps(14, t.discret))
                  : Text(nom,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: corps(16, recette == null ? t.encre : t.rouge, graisse: 600)),
            ),
          ),
        ),
      ),
      if (nom.isNotEmpty)
        IconButton(
          tooltip: 'Retirer',
          icon: Icon(Icons.close, size: 20, color: t.discret),
          onPressed: () {
            carnet.retirerRepas(cle);
            annoncer('Repas retiré', action: 'Annuler', surAction: () => carnet.remettreRepas(cle, repas!));
          },
        ),
    ]);
  }
}

/// Choisit ce qu'on mange à un créneau : une recette ou une simple note.
Future<void> choisirRepas(BuildContext context, String cle) {
  final jour = jourLong(lireJour(cle.substring(0, 10))).toLowerCase();
  return ouvrirFeuille<void>(context,
      titre: '${_nomMoment(cle.substring(11))}, $jour', contenu: (_) => _ChoixRepas(cle));
}

class _ChoixRepas extends StatefulWidget {
  const _ChoixRepas(this.cle);
  final String cle;

  @override
  State<_ChoixRepas> createState() => _ChoixRepasState();
}

class _ChoixRepasState extends State<_ChoixRepas> {
  final _texte = TextEditingController();

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  void _choisir({Recette? recette, String texte = ''}) {
    CarnetScope.of(context).planifier(widget.cle, recette: recette, texte: texte);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    final saisie = _texte.text.trim(), cherche = normaliser(saisie);
    final recettes = CarnetScope.of(context).recettes.where((r) => normaliser(r.titre).contains(cherche)).toList()
      ..sort((a, b) => normaliser(a.titre).compareTo(normaliser(b.titre)));
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TextField(
        controller: _texte,
        maxLength: 80,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Chercher, ou écrire « Restes »…', counterText: ''),
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) {
          if (saisie.isEmpty) return;
          // Le nom exact d'une recette la choisit, au lieu d'en faire une note
          final exacte = recettes.where((r) => normaliser(r.titre) == cherche).firstOrNull;
          exacte != null ? _choisir(recette: exacte) : _choisir(texte: saisie);
        },
      ),
      if (saisie.isEmpty && recettes.length > 2)
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: const Icon(Icons.casino_outlined),
            label: const Text('Donne-moi une idée'),
            onPressed: () {
              final r = CarnetScope.of(context).idee(widget.cle, Random());
              r == null ? annoncer('Tout est déjà prévu cette semaine.') : setState(() => _texte.text = r.titre);
            },
          ),
        ),
      if (saisie.isNotEmpty)
        ListTile(
          leading: const Icon(Icons.edit_note),
          title: Text('Noter simplement « $saisie »'),
          onTap: () => _choisir(texte: saisie),
        ),
      SizedBox(
        height: 300,
        child: recettes.isEmpty
            ? const Center(child: Indication('Aucune recette trouvée.'))
            : ListView.builder(
                itemCount: recettes.length,
                itemBuilder: (_, i) => ListTile(
                  title: Text(recettes[i].titre, style: corps(16, t.rouge, graisse: 600)),
                  onTap: () => _choisir(recette: recettes[i]),
                ),
              ),
      ),
      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
    ]);
  }
}

/// Place une recette sur l'un des 14 prochains jours.
Future<void> choisirCreneau(BuildContext context, Recette r) => ouvrirFeuille<void>(
      context,
      titre: 'Planifier ce plat',
      contenu: (context) {
        final t = Teintes.de(context);
        final carnet = CarnetScope.of(context);
        final d = DateTime.now();

        Widget bouton(DateTime jour, String moment) {
          final cle = '${cleJour(jour)}-$moment';
          final pris = carnet.planning.containsKey(cle);
          return Padding(
            padding: const EdgeInsets.only(left: 8),
            child: OutlinedButton(
              style: pris ? OutlinedButton.styleFrom(foregroundColor: t.discret, backgroundColor: t.trait) : null,
              onPressed: () async {
                final actuel = carnet.planning[cle];
                if (actuel != null) {
                  final nom = carnet.recette(actuel.recetteId)?.titre ?? actuel.texte;
                  final accord = await confirmer(context,
                      titre: 'Remplacer ce repas ?', texte: '« $nom » est déjà prévu.', action: 'Remplacer');
                  if (!accord || !context.mounted) return;
                }
                carnet.planifier(cle, recette: r);
                Navigator.pop(context);
                annoncer('Ajouté au planning');
              },
              child: Text(_nomMoment(moment)),
            ),
          );
        }

        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Indication('Les créneaux grisés sont déjà pris.'),
          for (var i = 0; i < 14; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(children: [
                Expanded(child: Text(jourLong(DateTime(d.year, d.month, d.day + i)))),
                for (final m in const ['midi', 'soir']) bouton(DateTime(d.year, d.month, d.day + i), m),
              ]),
            ),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
        ]);
      },
    );
