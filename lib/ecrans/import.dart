import 'package:flutter/material.dart';

import '../composants/choix_photo.dart';
import '../composants/communs.dart';
import '../donnees/lecture_photo.dart';
import '../logique/import_recette.dart';
import '../logique/modeles.dart';
import '../theme.dart';

/// Import d'un texte collé ou d'une photo ; rend une [Recette] à relire.
class EcranImport extends StatefulWidget {
  const EcranImport({super.key});

  @override
  State<EcranImport> createState() => _EcranImportState();
}

class _EcranImportState extends State<EcranImport> {
  final _texte = TextEditingController();
  bool _lecture = false;
  bool _depuisPhoto = false;
  String _etat = '';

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

  void _remplir() {
    if (_texte.text.trim().isEmpty) {
      setState(() => _etat = "Collez d'abord le texte de la recette, ou lisez une photo.");
      return;
    }
    final Recette? r = decouperRecette(_texte.text, depuisPhoto: _depuisPhoto);
    if (r == null) {
      setState(() => _etat = "Je n'ai pas trouvé d'ingrédients dans ce texte. Ajoutez une ligne "
          '« Ingrédients » avant la liste et « Préparation » avant les étapes.');
      return;
    }
    Navigator.pop(context, r);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Colonne(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 12, children: [
              Text('Importer une recette', style: plume(38, Teintes.de(context).bleu)),
              const Indication('Sur Marmiton ou un blog, copiez tout le texte de la page et collez-le ici. '
                  "Vous relirez la fiche avant de l'enregistrer."),
              TextField(
                controller: _texte,
                minLines: 8,
                maxLines: 16,
                decoration: const InputDecoration(hintText: 'Collez ici le texte de la recette'),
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
