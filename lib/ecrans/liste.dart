import 'package:flutter/material.dart';

import '../appli.dart';
import '../composants/communs.dart';
import '../donnees/carnet.dart';
import '../logique/dates.dart';
import '../logique/modeles.dart';
import '../logique/tri.dart';
import '../theme.dart';
import 'corbeille.dart';
import 'fiche.dart';
import 'filtres.dart';
import 'formulaire.dart';
import 'sauvegarde.dart';

const _pastilles = ['Tout', 'Entrée', 'Plat', 'Dessert', _favoris];
const _favoris = '♥';

/// Accueil : recherche, filtres et liste des recettes.
class EcranListe extends StatefulWidget {
  const EcranListe({super.key, this.surCompte});
  final void Function(BuildContext)? surCompte;

  @override
  State<EcranListe> createState() => _EcranListeState();
}

class _EcranListeState extends State<EcranListe> {
  final _recherche = TextEditingController();
  Filtres _filtres = const Filtres();
  bool _favorisSeuls = false;

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  List<Recette> _visibles(List<Recette> toutes, Filtres filtres) =>
      filtrer(toutes, filtres, recherche: _recherche.text, favoris: _favorisSeuls);

  void _ouvrir(Widget ecran) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ecran));

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    final carnet = CarnetScope.of(context);
    final visibles = _visibles(carnet.recettes, _filtres);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: t.rouge,
        foregroundColor: t.papier,
        shape: const CircleBorder(),
        tooltip: 'Ajouter une recette',
        onPressed: () => _ouvrir(const Formulaire()),
        child: const Icon(Icons.add, size: 28),
      ),
      body: Colonne(
        child: Column(children: [
          UneLigne('Recettes des Coulons', style: plume(38, t.rouge)),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 8),
            child: TextField(
              controller: _recherche,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Nom ou ingrédient',
                prefixIcon: Icon(Icons.search, color: t.discret),
                suffixIcon: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (_recherche.text.isNotEmpty)
                    IconButton(
                      tooltip: 'Effacer la recherche',
                      icon: const Icon(Icons.close),
                      onPressed: () => setState(_recherche.clear),
                    ),
                  IconButton(
                    tooltip: 'Trier et filtrer',
                    icon: Badge(
                        isLabelVisible: _pastilles.contains(_filtres.categorie)
                            ? _filtres.avec(categorie: '').actifs
                            : _filtres.actifs, backgroundColor: t.rouge, child: const Icon(Icons.tune)),
                    onPressed: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      ouvrirFiltres(
                        context,
                        filtres: _filtres,
                        recettes: carnet.recettes,
                        compter: (f) => _visibles(carnet.recettes, f).length,
                        surChoix: (f) => setState(() => _filtres = f),
                      );
                    },
                  ),
                ]),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [for (final f in _pastilles) _pastille(f, t)],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              itemCount: visibles.length + 1,
              separatorBuilder: (_, _) => const SizedBox(height: 9),
              itemBuilder: (context, i) =>
                  i < visibles.length ? _ligne(visibles[i], t) : _pied(carnet, visibles.isEmpty),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _pastille(String nom, Teintes t) {
    final actif = switch (nom) {
      _favoris => _favorisSeuls,
      'Tout' => !_favorisSeuls && _filtres.categorie.isEmpty,
      _ => !_favorisSeuls && _filtres.categorie == nom,
    };
    return Semantics(
      selected: actif,
      button: true,
      label: nom == _favoris ? 'Favoris' : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
        child: Material(
          color: actif ? t.beurre : Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => setState(() {
              _favorisSeuls = nom == _favoris;
              _filtres = _filtres.avec(categorie: nom == 'Tout' || nom == _favoris ? '' : nom);
            }),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                child: nom == _favoris
                    ? Icon(Icons.favorite, size: 18, color: t.rouge)
                    : Text(nom, style: corps(14, actif ? t.encre : t.discret, graisse: 600)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ligne(Recette r, Teintes t) => Papier(
        nappe: false,
        marge: EdgeInsets.zero,
        child: InkWell(
          onTap: () => _ouvrir(Fiche(r.id)),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: PhotoCarnet(
                  r.vignette,
                  largeur: 58,
                  hauteur: 58,
                  siVide: Container(
                    width: 58,
                    height: 58,
                    color: t.trait,
                    alignment: Alignment.center,
                    child: Text(r.titre.characters.first.toUpperCase(), style: plume(32, t.vert)),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(r.titre,
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: corps(16, t.encre, graisse: 600)),
                  if (r.tempsTotal > 0) Text(duree(r.tempsTotal), style: corps(14, t.discret)),
                ]),
              ),
              if (r.favori) Icon(Icons.favorite, size: 18, color: t.rouge),
            ]),
          ),
        ),
      );

  Widget _pied(Carnet carnet, bool vide) {
    final n = carnet.corbeille.length;
    final lien = TextButton.styleFrom(
        foregroundColor: Teintes.de(context).discret, textStyle: corps(13, Teintes.de(context).discret));
    return Column(children: [
      if (vide)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: !carnet.charge
              ? const CircularProgressIndicator()
              : Indication(
                  carnet.recettes.isEmpty
                      ? "Aucune recette pour l'instant.\nTouchez + pour en ajouter une."
                      : 'Aucune recette trouvée.',
                  centre: true),
        ),
      const SizedBox(height: 8),
      Wrap(alignment: WrapAlignment.center, children: [
        TextButton(
            style: lien,
            onPressed: () => ouvrirCorbeille(context),
            child: Text(n == 0 ? 'Corbeille' : 'Corbeille ($n)')),
        TextButton(style: lien, onPressed: () => ouvrirSauvegarde(context), child: const Text('Sauvegarde')),
        if (widget.surCompte != null)
          TextButton(style: lien, onPressed: () => widget.surCompte!(context), child: const Text('Compte')),
      ]),
      if (widget.surCompte == null)
        const Padding(
          padding: EdgeInsets.only(top: 4),
          child: Indication('Mode essai : le carnet reste sur cet appareil.', centre: true),
        ),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text('Version $versionAppli', style: corps(13, Teintes.de(context).discret)),
      ),
    ]);
  }
}
