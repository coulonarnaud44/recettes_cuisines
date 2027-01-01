import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../composants/choix_photo.dart';
import '../composants/communs.dart';
import '../donnees/carnet.dart';
import '../donnees/photos.dart';
import '../logique/modeles.dart';
import '../theme.dart';
import 'fiche.dart';
import 'import.dart';

/// Création ou modification d'une recette.
class Formulaire extends StatefulWidget {
  const Formulaire({super.key, this.recette, this.photo = '', this.aImporter = ''});

  /// Recette à modifier, ou null pour une nouvelle.
  final Recette? recette;
  final String photo;

  /// Lien ou texte reçu d'une autre appli, à importer dès l'ouverture.
  final String aImporter;

  @override
  State<Formulaire> createState() => _FormulaireState();
}

class _FormulaireState extends State<Formulaire> {
  final _titre = TextEditingController();
  final _preparation = TextEditingController();
  final _cuisson = TextEditingController();
  final _parts = TextEditingController();
  final _etiquettes = TextEditingController();
  final _ingredients = TextEditingController();
  final _etapes = TextEditingController();
  final _mot = TextEditingController();
  late final _champs = [_titre, _preparation, _cuisson, _parts, _etiquettes, _ingredients, _etapes, _mot];
  String _categorie = 'Plat';
  PhotoPrete? _nouvellePhoto;
  bool _photoRetiree = false;
  String? _erreur;
  late String _depart;

  bool get _creation => widget.recette == null;
  bool get _modifie => _empreinte() != _depart || _nouvellePhoto != null || _photoRetiree;

  @override
  void initState() {
    super.initState();
    _remplir(widget.recette ?? const Recette(titre: ''));
    _depart = _empreinte();
    if (widget.aImporter.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _importer(widget.aImporter));
    }
  }

  @override
  void dispose() {
    for (final c in _champs) {
      c.dispose();
    }
    super.dispose();
  }

  String _empreinte() => [..._champs.map((c) => c.text), _categorie].join('\u0000');

  void _remplir(Recette r) {
    String nombre(int n) => n > 0 ? '$n' : '';
    _titre.text = r.titre;
    _categorie = r.categorie;
    _preparation.text = nombre(r.preparation);
    _cuisson.text = nombre(r.cuisson);
    _parts.text = nombre(r.parts);
    _etiquettes.text = r.etiquettes.join(', ');
    _ingredients.text = r.ingredients.join('\n');
    _etapes.text = r.etapes.join('\n');
    _mot.text = r.mot;
  }

  Future<void> _importer([String texte = '']) async {
    final r = await Navigator.push(context, MaterialPageRoute<Import>(builder: (_) => EcranImport(texte: texte)));
    if (r == null || !mounted) return;
    setState(() {
      _remplir(r.recette);
      _nouvellePhoto = r.photo ?? _nouvellePhoto;
    });
    annoncer('Relisez la fiche, puis enregistrez');
  }

  Future<void> _choisirPhoto() async {
    final p = await demanderPhotoPrete(context);
    if (p == null || !mounted) return;
    setState(() {
      _nouvellePhoto = p;
      _photoRetiree = false;
    });
  }

  static List<String> _lignes(String s) => s
      .split('\n')
      .map((l) => l.replaceFirst(RegExp(r'^\s*[-•*]\s*'), '').trim())
      .where((l) => l.isNotEmpty)
      .toList();

  void _enregistrer() {
    final titre = _titre.text.trim();
    if (titre.isEmpty) {
      setState(() => _erreur = 'Donnez un nom à la recette.');
      annoncer('Donnez un nom à la recette.');
      return;
    }
    final carnet = CarnetScope.of(context);
    final id = carnet.enregistrer(
      Recette(
        id: widget.recette?.id ?? '',
        titre: titre,
        categorie: _categorie,
        preparation: int.tryParse(_preparation.text) ?? 0,
        cuisson: int.tryParse(_cuisson.text) ?? 0,
        parts: int.tryParse(_parts.text) ?? 0,
        etiquettes: _etiquettes.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
        ingredients: _lignes(_ingredients.text),
        etapes: _lignes(_etapes.text),
        mot: _mot.text.trim(),
      ),
      photo: _nouvellePhoto,
      retirerPhoto: _photoRetiree,
    );
    annoncer('Recette enregistrée dans le carnet');
    if (_creation) {
      Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (_) => Fiche(id)));
    } else {
      Navigator.pop(context);
    }
  }

  Future<void> _quitter() async {
    if (!_modifie ||
        await confirmer(context,
            titre: 'Quitter sans enregistrer ?',
            texte: 'Ce que vous venez de saisir sera perdu.',
            action: 'Quitter')) {
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (parti, _) {
        if (!parti) _quitter();
      },
      child: Scaffold(
        appBar: AppBar(leading: CloseButton(onPressed: _quitter)),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Colonne(
              child: DeuxBoutons(
                gauche: OutlinedButton(onPressed: _quitter, child: const Text('Annuler')),
                droite: FilledButton.icon(
                    onPressed: _enregistrer, icon: const Icon(Icons.check), label: const Text('Enregistrer')),
              ),
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Colonne(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Text(_creation ? 'Nouvelle recette' : 'Modifier la recette', style: plume(38, t.rouge)),
                if (_creation)
                  OutlinedButton.icon(
                    onPressed: _importer,
                    icon: const Icon(Icons.content_paste_go),
                    label: const Text('Importer un lien, un texte, une photo'),
                  ),
                Champ(
                  nom: 'Nom de la recette',
                  child: TextField(
                    controller: _titre,
                    maxLength: 120,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                        hintText: 'Ex. Le gratin de Mamie', counterText: '', errorText: _erreur),
                    onChanged: (_) {
                      if (_erreur != null) setState(() => _erreur = null);
                    },
                  ),
                ),
                Champ(
                  nom: 'Catégorie',
                  child: DropdownButtonFormField<String>(
                    key: ValueKey(_categorie),
                    initialValue: _categorie,
                    isExpanded: true,
                    items: [for (final c in categories) DropdownMenuItem(value: c, child: Text(c))],
                    onChanged: (c) => setState(() => _categorie = c ?? _categorie),
                  ),
                ),
                Row(spacing: 10, crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Expanded(child: _nombre('Prép. (min)', _preparation)),
                  Expanded(child: _nombre('Cuisson (min)', _cuisson)),
                  Expanded(child: _nombre('Parts', _parts)),
                ]),
                Champ(
                  nom: 'Étiquettes',
                  child: TextField(
                      controller: _etiquettes, decoration: const InputDecoration(hintText: 'rapide, Noël')),
                ),
                Champ(nom: 'Photo', child: _photo(t)),
                _long('Ingrédients', _ingredients, '1 kg de pommes de terre\n50 cl de crème',
                    "Un ingrédient par ligne, quantité en premier : elle s'ajustera au nombre de parts."),
                _long('Étapes', _etapes, 'Préchauffer le four à 180 °C.\nCuire 45 minutes.',
                    'Une étape par ligne. Une durée (« 45 minutes ») devient un minuteur.'),
                _long('Le mot de la cuisinière', _mot, "Astuces, variantes, d'où vient la recette…", null),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _nombre(String nom, TextEditingController c) => Champ(
        nom: nom,
        child: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
        ),
      );

  Widget _long(String nom, TextEditingController c, String exemple, String? aide) => Champ(
        nom: nom,
        aide: aide,
        child: TextField(
          controller: c,
          minLines: 4,
          maxLines: null,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(hintText: exemple),
        ),
      );

  Widget _photo(Teintes t) {
    // La grande photo peut manquer sans réseau : la vignette la remplace
    final actuelle = widget.photo.isEmpty ? widget.recette?.vignette ?? '' : widget.photo;
    final affichee = _nouvellePhoto?.grande ?? (_photoRetiree ? '' : actuelle);
    return Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
      if (affichee.isNotEmpty) PhotoCarnet(affichee, largeur: 96, hauteur: 72),
      OutlinedButton.icon(
        onPressed: _choisirPhoto,
        icon: const Icon(Icons.photo_camera_outlined),
        label: Text(affichee.isEmpty ? 'Ajouter une photo' : 'Changer'),
      ),
      if (affichee.isNotEmpty)
        TextButton(
          style: TextButton.styleFrom(foregroundColor: t.rouge),
          onPressed: () => setState(() {
            _nouvellePhoto = null;
            _photoRetiree = actuelle.isNotEmpty;
          }),
          child: const Text('Retirer'),
        ),
    ]);
  }
}
