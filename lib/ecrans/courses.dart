import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../composants/communs.dart';
import '../composants/envoi.dart';
import '../donnees/carnet.dart';
import '../logique/courses.dart';
import '../logique/modeles.dart';
import '../logique/quantites.dart';
import '../logique/texte.dart';
import '../theme.dart';

final _chiffres = FilteringTextInputFormatter.allow(RegExp('[0-9.,]'));
double? _lireNombre(String s) {
  final v = double.tryParse(s.trim().replaceFirst(',', '.'));
  return v != null && v > 0 ? v : null;
}

/// Liste déroulante des unités.
class ChoixUnite extends StatelessWidget {
  const ChoixUnite({super.key, required this.valeur, required this.surChoix});
  final String valeur;
  final ValueChanged<String> surChoix;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        // La clé force l'affichage de la nouvelle valeur après un ajout
        key: ValueKey(valeur),
        initialValue: unites.contains(valeur) ? valeur : '',
        isExpanded: true,
        items: [for (final u in unites) DropdownMenuItem(value: u, child: Text(u.isEmpty ? 'unité' : u))],
        onChanged: (u) => surChoix(u ?? ''),
      );
}

/// Liste de courses, triée par rayon.
class EcranCourses extends StatefulWidget {
  const EcranCourses({super.key});

  @override
  State<EcranCourses> createState() => _EcranCoursesState();
}

class _EcranCoursesState extends State<EcranCourses> {
  final _nom = TextEditingController();
  final _quantite = TextEditingController();
  final _foyerNom = FocusNode();
  String _unite = '';

  @override
  void dispose() {
    _nom.dispose();
    _quantite.dispose();
    _foyerNom.dispose();
    super.dispose();
  }

  void _ajouter() {
    final nom = _nom.text.trim();
    if (nom.isNotEmpty) {
      final q = _lireNombre(_quantite.text);
      // Tout peut être écrit dans le nom : « 1 kg de farine »
      final lu = q == null ? lireArticle(nom) : (nom: nom, quantite: q, unite: _unite);
      CarnetScope.of(context)
          .ajouterArticles([Article(nom: lu.nom, quantite: lu.quantite, unite: lu.unite)]);
      setState(() {
        _nom.clear();
        _quantite.clear();
        _unite = '';
      });
    }
    _foyerNom.requestFocus();
  }

  void _avecTexte(List<Article> articles, void Function(String) action) {
    final texte = texteListe(articles);
    texte.isEmpty ? annoncer('La liste est vide.') : action(texte);
  }

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    final carnet = CarnetScope.of(context);
    final coches = carnet.articles.where((a) => a.coche).toList();
    final parRayon = {
      for (final code in rayons.keys)
        code: carnet.articles.where((a) => !a.coche && a.rayonEffectif == code).toList(),
    }..removeWhere((_, l) => l.isEmpty);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
      children: [
        Colonne(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text('La liste de courses', style: plume(38, t.rouge))),
              IconButton(
                tooltip: 'Envoyer la liste',
                icon: const Icon(Icons.share_outlined),
                onPressed: () =>
                    _avecTexte(carnet.articles, (s) => envoyer(s, sujet: 'Liste de courses')),
              ),
            ]),
            const SizedBox(height: 10),
            _saisie(),
            const SizedBox(height: 14),
            Papier(
              marge: const EdgeInsets.fromLTRB(6, 4, 4, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (carnet.articles.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Indication('La liste est vide. Ajoutez des articles ici ou depuis une recette.'),
                  ),
                for (final e in parRayon.entries) ...[
                  _titreGroupe(rayons[e.key]!, corps(13, t.vert, graisse: 600)),
                  for (final a in e.value) _ligne(a, carnet, t),
                ],
                if (coches.isNotEmpty) ...[
                  _titreGroupe('Dans le panier', plume(22, t.discret)),
                  for (final a in coches) _ligne(a, carnet, t),
                ],
              ]),
            ),
            const SizedBox(height: 16),
            DeuxBoutons(
              gauche: OutlinedButton.icon(
                icon: const Icon(Icons.done_all),
                label: const Text('Vider les cochés'),
                onPressed: () {
                  final retires = carnet.viderCoches();
                  retires.isEmpty
                      ? annoncer('Aucun article coché.')
                      : annoncer('${pluriel(retires.length, 'article retiré')} de la liste',
                          action: 'Annuler', surAction: () => carnet.remettreArticles(retires));
                },
              ),
              droite: OutlinedButton.icon(
                icon: const Icon(Icons.copy),
                label: const Text('Copier la liste'),
                onPressed: () => _avecTexte(carnet.articles, (s) => copier(s, 'Liste copiée')),
              ),
            ),
          ]),
        ),
      ],
    );
  }

  Widget _saisie() => Column(children: [
        TextField(
          controller: _nom,
          focusNode: _foyerNom,
          textInputAction: TextInputAction.done,
          onEditingComplete: _ajouter,
          decoration: const InputDecoration(hintText: 'Article (ex. farine, 10 œufs)'),
        ),
        const SizedBox(height: 8),
        Row(children: [
          SizedBox(
            width: MediaQuery.textScalerOf(context).scale(76).clamp(76, 100),
            child: TextField(
              controller: _quantite,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [_chiffres],
              decoration: const InputDecoration(hintText: 'Qté'),
              onSubmitted: (_) => _ajouter(),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(width: 124, child: ChoixUnite(valeur: _unite, surChoix: (u) => setState(() => _unite = u))),
          const SizedBox(width: 8),
          Expanded(child: FilledButton(onPressed: _ajouter, child: const UneLigne('Ajouter'))),
        ]),
      ]);

  Widget _titreGroupe(String texte, TextStyle style) =>
      Padding(padding: const EdgeInsets.fromLTRB(10, 12, 10, 2), child: Text(texte, style: style));

  Widget _ligne(Article a, Carnet carnet, Teintes t) {
    final q = libelleQuantite(a);
    return Row(key: ValueKey(a.id), children: [
      Checkbox(
        value: a.coche,
        semanticLabel: a.nom,
        onChanged: (v) => carnet.cocher(a, v ?? false),
      ),
      Expanded(
        child: InkWell(
          onTap: () => carnet.cocher(a, !a.coche),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(majuscule(a.nom),
                    style: corps(16, a.coche ? t.discret : t.encre)
                        .copyWith(decoration: a.coche ? TextDecoration.lineThrough : null)),
                if (a.origine.isNotEmpty) Text(a.origine, style: corps(12.5, t.discret).copyWith(height: 1.2)),
              ],
            ),
          ),
        ),
      ),
      TextButton(
        onPressed: () =>
            ouvrirFeuille<void>(context, titre: "Modifier l'article", contenu: (_) => _ModifierArticle(a)),
        child: Text(q.isEmpty ? '+ qté' : q,
            semanticsLabel: q.isEmpty ? 'Modifier ${a.nom}' : '$q, modifier ${a.nom}',
            style: corps(14, q.isEmpty ? t.discret : t.rouge, graisse: 600)),
      ),
      IconButton(
        tooltip: 'Supprimer',
        icon: Icon(Icons.close, size: 20, color: t.discret),
        onPressed: () {
          carnet.supprimerArticle(a.id);
          annoncer('${majuscule(a.nom)} : retiré',
              action: 'Annuler', surAction: () => carnet.remettreArticles([a]));
        },
      ),
    ]);
  }
}

class _ModifierArticle extends StatefulWidget {
  const _ModifierArticle(this.article);
  final Article article;

  @override
  State<_ModifierArticle> createState() => _ModifierArticleState();
}

class _ModifierArticleState extends State<_ModifierArticle> {
  late final _nom = TextEditingController(text: widget.article.nom);
  late final _quantite = TextEditingController(
      text: widget.article.quantite == null ? '' : ecrireNombre(widget.article.quantite!));
  late String _unite = widget.article.unite;
  late String _rayon = widget.article.rayonEffectif;

  @override
  void dispose() {
    _nom.dispose();
    _quantite.dispose();
    super.dispose();
  }

  void _bouger(int sens) {
    final v = (_lireNombre(_quantite.text) ?? 0) + sens * pasQuantite(_unite);
    setState(() => _quantite.text = v <= 0 ? '' : ecrireNombre(v));
  }

  void _enregistrer() {
    final nom = _nom.text.trim();
    if (nom.isEmpty) return;
    CarnetScope.of(context).modifierArticle(widget.article.id,
        nom: nom, quantite: _lireNombre(_quantite.text), unite: _unite, rayon: _rayon);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Champ(nom: 'Article', child: TextField(controller: _nom)),
        const SizedBox(height: 12),
        Champ(
          nom: 'Quantité',
          child: Row(children: [
            IconButton(tooltip: 'Moins', icon: const Icon(Icons.remove_circle_outline), onPressed: () => _bouger(-1)),
            Expanded(
              child: TextField(
                controller: _quantite,
                textAlign: TextAlign.center,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [_chiffres],
              ),
            ),
            IconButton(tooltip: 'Plus', icon: const Icon(Icons.add_circle_outline), onPressed: () => _bouger(1)),
            SizedBox(width: 124, child: ChoixUnite(valeur: _unite, surChoix: (u) => setState(() => _unite = u))),
          ]),
        ),
        const SizedBox(height: 12),
        Champ(
          nom: 'Rayon',
          child: DropdownButtonFormField<String>(
            initialValue: _rayon,
            isExpanded: true,
            items: [for (final e in rayons.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
            onChanged: (v) => _rayon = v ?? _rayon,
          ),
        ),
        const SizedBox(height: 16),
        DeuxBoutons(
          gauche: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          droite: FilledButton(onPressed: _enregistrer, child: const Text('Enregistrer')),
        ),
      ]);
}
