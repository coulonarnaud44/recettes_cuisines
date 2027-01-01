import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../composants/choix_photo.dart';
import '../composants/communs.dart';
import '../donnees/lecture_photo.dart';
import '../donnees/lien.dart';
import '../donnees/photos.dart';
import '../logique/import_lien.dart';
import '../logique/import_recette.dart';
import '../logique/modeles.dart';
import '../theme.dart';

/// Recette importée, à relire, avec sa photo si elle vient d'un site.
typedef Import = ({Recette recette, PhotoPrete? photo});

/// Import d'un lien, d'un texte collé ou d'une photo ; rend un [Import].
class EcranImport extends StatefulWidget {
  const EcranImport({super.key, this.texte = ''});

  /// Lien ou texte reçu d'une autre appli, traité aussitôt.
  final String texte;

  @override
  State<EcranImport> createState() => _EcranImportState();
}

class _EcranImportState extends State<EcranImport> {
  late final _texte = TextEditingController(text: widget.texte);
  bool _lecture = false;
  bool _depuisPhoto = false;
  String _etat = '';

  @override
  void initState() {
    super.initState();
    if (widget.texte.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _remplir());
  }

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  Future<void> _lirePhoto() async {
    // Plus grande que les photos du carnet : le texte doit rester net
    final photo = await demanderPhoto(context, cote: 2600);
    if (photo == null || !mounted) return;
    setState(() {
      _lecture = true;
      _etat = 'Lecture de la photo…';
    });
    var etat = '';
    try {
      final lu = (await lireTextePhoto(photo)).trim();
      if (!mounted) return;
      if (lu.isEmpty) {
        etat = 'Aucun texte trouvé. Essayez avec une photo plus nette, bien à plat.';
      } else {
        // Une recette peut tenir sur deux pages : les photos s'ajoutent
        _texte.text = _texte.text.trim().isEmpty ? lu : '${_texte.text.trim()}\n$lu';
        _depuisPhoto = true;
        etat = 'Texte lu. Corrigez-le si besoin, ajoutez une autre page, ou remplissez la fiche.';
      }
    } on Object catch (e) {
      debugPrint('Lecture de photo : $e');
      etat = "La photo n'a pas pu être lue. Une connexion est nécessaire à la première lecture.";
    }
    if (!mounted) return;
    setState(() {
      _lecture = false;
      _etat = etat;
    });
  }

  Future<void> _ouvrirLien(Uri lien) async {
    setState(() {
      _lecture = true;
      _etat = 'Lecture de ${lien.host}…';
    });
    var etat = "Je n'ai pas trouvé de recette sur cette page. Copiez son texte et collez-le ici.";
    try {
      final r = await importerLien(lien);
      if (!mounted) return;
      if (r != null) return Navigator.pop<Import>(context, r);
    } on Object catch (e) {
      debugPrint('Import de $lien : $e');
      etat = kIsWeb
          ? "Un navigateur ne permet pas de lire un autre site : copiez le texte de la page et "
              "collez-le ici. L'appli Android, elle, sait ouvrir les liens."
          : "Cette page n'a pas pu être ouverte. Vérifiez la connexion, ou copiez son texte ici.";
    }
    if (!mounted) return;
    setState(() {
      _lecture = false;
      _etat = etat;
    });
  }

  void _remplir() {
    if (_texte.text.trim().isEmpty) {
      setState(() => _etat = "Collez d'abord le texte de la recette, ou lisez une photo.");
      return;
    }
    final lien = trouverLien(_texte.text);
    if (lien != null) {
      _ouvrirLien(lien);
      return;
    }
    final Recette? r = decouperRecette(_texte.text, depuisPhoto: _depuisPhoto);
    if (r == null) {
      setState(() => _etat = "Je n'ai pas trouvé d'ingrédients dans ce texte. Ajoutez une ligne "
          '« Ingrédients » avant la liste et « Préparation » avant les étapes.');
      return;
    }
    Navigator.pop<Import>(context, (recette: r, photo: null));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Colonne(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
              Text('Importer une recette', style: plume(38, Teintes.de(context).rouge)),
              const Indication('${kIsWeb ? '' : 'Collez le lien de la recette (Marmiton, un blog…). Sinon, '}'
                  '${kIsWeb ? 'Sur Marmiton ou un blog, copiez' : 'copiez'} tout le texte de la page et collez-le ici. '
                  "Vous relirez la fiche avant de l'enregistrer."),
              TextField(
                controller: _texte,
                minLines: 8,
                maxLines: 16,
                decoration: const InputDecoration(hintText: kIsWeb ? 'Collez ici le texte de la recette' : 'Collez ici le lien ou le texte'),
                onChanged: (v) {
                  if (v.isEmpty) _depuisPhoto = false;
                },
              ),
              OutlinedButton.icon(
                onPressed: _lecture ? null : _lirePhoto,
                icon: _lecture
                    ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.document_scanner_outlined),
                label: const Text('Lire une photo (livre, fiche)'),
              ),
              FilledButton.icon(
                onPressed: _lecture ? null : _remplir,
                icon: const Icon(Icons.check),
                label: const Text('Remplir la fiche'),
              ),
              if (_etat.isNotEmpty) Indication(_etat),
            ]),
          ),
        ),
      );
}
