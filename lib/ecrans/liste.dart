import 'package:flutter/material.dart';

import '../composants/communs.dart';
import '../donnees/carnet.dart';
import '../logique/dates.dart';
import '../logique/modeles.dart';
import '../logique/texte.dart';
import '../theme.dart';
import 'corbeille.dart';
import 'fiche.dart';
import 'formulaire.dart';
import 'sauvegarde.dart';

const _filtres = ['Tout', 'Entrée', 'Plat', 'Dessert', _favoris];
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
  String _filtre = 'Tout';

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  List<Recette> _visibles(List<Recette> toutes) {
    // Chaque mot doit être trouvé : « poulet citron » cherche les deux
    final mots = normaliser(_recherche.text).split(RegExp(r'\s+')).where((m) => m.isNotEmpty);
    return toutes.where((r) {
      if (_filtre == _favoris && !r.favori) return false;
      if (_filtre != 'Tout' && _filtre != _favoris && r.categorie != _filtre) return false;
      if (mots.isEmpty) return true;
      final texte = normaliser([r.titre, ...r.ingredients, ...r.etiquettes].join(' '));
      return mots.every(texte.contains);
    }).toList()
      ..sort((a, b) => normaliser(a.titre).compareTo(normaliser(b.titre)));
  }

  void _ouvrir(Widget ecran) => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => ecran));

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    final carnet = CarnetScope.of(context);
    final visibles = _visibles(carnet.recettes);
    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: t.encre,
        foregroundColor: t.fond,
        shape: const CircleBorder(),
        tooltip: 'Ajouter une recette',
        onPressed: () => _ouvrir(const Formulaire()),
        child: const Icon(Icons.add, size: 28),
      ),
      body: Colonne(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: _recherche,
              textInputAction: TextInputAction.search,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: 'Rechercher un nom, un ingrédient',
                prefixIcon: Icon(Icons.search, color: t.discret),
                suffixIcon: _recherche.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Effacer la recherche',
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(_recherche.clear),
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [for (final f in _filtres) _pastille(f, t)],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              itemCount: visibles.length + 1,
              separatorBuilder: (_, i) => i < visibles.length - 1 ? const Divider() : const SizedBox.shrink(),
              itemBuilder: (context, i) =>
                  i < visibles.length ? _ligne(visibles[i], t) : _pied(carnet, visibles.isEmpty),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _pastille(String nom, Teintes t) {
    final actif = nom == _filtre;
    return Semantics(
      selected: actif,
      button: true,
      label: nom == _favoris ? 'Favoris' : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 5),
        child: Material(
          color: actif ? t.encre : Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: () => setState(() => _filtre = nom),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Center(
                child: nom == _favoris
                    ? Icon(Icons.favorite, size: 18, color: actif ? t.fond : t.rouge)
                    : Text(nom, style: corps(14, actif ? t.fond : t.discret, graisse: 600)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ligne(Recette r, Teintes t) => InkWell(
        onTap: () => _ouvrir(Fiche(r.id)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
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
                  child: Text(r.titre.characters.first.toUpperCase(), style: plume(28, t.discret)),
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
            if (r.favori) Icon(Icons.favorite, size: 16, color: t.rouge),
          ]),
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
    ]);
  }
}
