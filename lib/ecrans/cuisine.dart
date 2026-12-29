import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../donnees/carnet.dart';
import '../logique/durees.dart';
import '../logique/minuteurs.dart';
import '../logique/quantites.dart';
import '../composants/communs.dart';
import '../theme.dart';
import 'fiche.dart';

/// Étape par étape : une étape à l'écran, on glisse pour la suivante.
class ModeCuisine extends StatefulWidget {
  const ModeCuisine(this.id, {super.key, this.facteur = 1});
  final String id;
  final double facteur;

  @override
  State<ModeCuisine> createState() => _ModeCuisineState();
}

class _ModeCuisineState extends State<ModeCuisine> {
  final _pages = PageController();
  int _etape = 0;
  bool _ingredients = false;

  @override
  void initState() {
    super.initState();
    Minuteurs.instance.modeCuisine = true;
  }

  @override
  void dispose() {
    Minuteurs.instance.modeCuisine = false;
    _pages.dispose();
    super.dispose();
  }

  void _aller(int etape) =>
      _pages.animateToPage(etape, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    final carnet = CarnetScope.of(context);
    final r = carnet.recette(widget.id);
    if (r == null || r.etapes.isEmpty) {
      return Scaffold(
          appBar: AppBar(), body: const Center(child: Text("Cette recette n'est plus dans le carnet.")));
    }
    final n = r.etapes.length;
    final etape = _etape.clamp(0, n - 1);
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowRight): () => _aller((etape + 1).clamp(0, n - 1)),
        const SingleActivator(LogicalKeyboardKey.arrowLeft): () => _aller((etape - 1).clamp(0, n - 1)),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          backgroundColor: t.papier,
          appBar: AppBar(
            backgroundColor: t.papier,
            leading: const CloseButton(),
            title: Text(r.titre, style: plume(26, t.bleu)),
          ),
          body: SafeArea(
            child: Colonnes(
              children: [
                LinearProgressIndicator(
                    value: (etape + 1) / n, minHeight: 5, color: t.rouge, backgroundColor: t.trait),
                // Les bulles des minuteurs ne doivent pas cacher les ingrédients
                ListenableBuilder(
                  listenable: Minuteurs.instance,
                  builder: (_, _) => SizedBox(height: 50.0 * Minuteurs.instance.actifs.length),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 8, 0),
                  child: Row(children: [
                    Expanded(
                        child: Align(
                            alignment: Alignment.centerLeft,
                            child: UneLigne('Étape ${etape + 1} / $n', style: plume(32, t.rouge)))),
                    if (r.ingredients.isNotEmpty)
                      TextButton(
                        onPressed: () => setState(() => _ingredients = !_ingredients),
                        child: Text(_ingredients ? 'Masquer' : 'Ingrédients'),
                      ),
                  ]),
                ),
                if (_ingredients)
                  ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.32),
                    child: ListView(
                      shrinkWrap: true,
                      padding: const EdgeInsets.fromLTRB(18, 4, 18, 8),
                      children: [
                        for (final l in r.ingredients)
                          Builder(builder: (_) {
                            final a = ajuster(l, widget.facteur);
                            return Text('• ${a.quantite}${a.reste}');
                          }),
                      ],
                    ),
                  ),
                Expanded(
                  child: PageView.builder(
                    controller: _pages,
                    itemCount: n,
                    onPageChanged: (i) => setState(() => _etape = i),
                    itemBuilder: (_, i) => _page(r.etapes[i], t),
                  ),
                ),
                if (etape == 0 && n > 1)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text("Glissez vers la gauche pour l'étape suivante",
                        textAlign: TextAlign.center, style: corps(13, t.discret)),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: Row(children: [
                    Expanded(
                      flex: 5,
                      child: OutlinedButton(
                          onPressed: etape > 0 ? () => _aller(etape - 1) : null, child: const UneLigne('Précédente')),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 7,
                      child: etape < n - 1
                          ? FilledButton(onPressed: () => _aller(etape + 1), child: const UneLigne('Suivante'))
                          : FilledButton.icon(
                              icon: const Icon(Icons.check),
                              label: const UneLigne("C'est prêt !"),
                              onPressed: () {
                                Navigator.pop(context);
                                noterCuisinee(carnet, r);
                              },
                            ),
                    ),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _page(String etape, Teintes t) => SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(etape, style: corps(24, t.encre)),
          const SizedBox(height: 18),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final d in trouverDurees(etape))
              OutlinedButton.icon(
                onPressed: () => Minuteurs.instance.lancer(d.duree, d.texte),
                icon: const Icon(Icons.timer_outlined),
                label: Text('Minuteur ${d.texte}'),
              ),
          ]),
        ]),
      );
}

/// Colonne pleine hauteur, limitée en largeur sur grand écran.
class Colonnes extends StatelessWidget {
  const Colonnes({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      );
}
