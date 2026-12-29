import 'package:flutter/material.dart';

import '../composants/choix_photo.dart';
import '../composants/communs.dart';
import '../composants/photo_plein_ecran.dart';
import '../donnees/carnet.dart';
import '../logique/dates.dart';
import '../logique/modeles.dart';
import '../theme.dart';

/// « Notre journal » : les notes datées d'une recette.
class JournalRecette extends StatefulWidget {
  const JournalRecette(this.recetteId, {super.key});
  final String recetteId;

  @override
  State<JournalRecette> createState() => _JournalRecetteState();
}

class _JournalRecetteState extends State<JournalRecette> {
  Stream<List<NoteJournal>>? _notes;

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    final carnet = CarnetScope.of(context);
    _notes ??= carnet.journalDe(widget.recetteId);
    return StreamBuilder(
      stream: _notes,
      builder: (context, etat) {
        final notes = etat.data ?? const <NoteJournal>[];
        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (etat.hasError)
            const Indication("Le journal n'est pas joignable pour le moment.")
          else if (etat.hasData && notes.isEmpty)
            const Indication('Notez ici vos réglages, vos variantes ou une photo du plat réussi.'),
          for (final n in notes) _note(n, carnet, t),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => ouvrirFeuille<void>(context,
                titre: 'Ajouter une note', contenu: (_) => _NouvelleNote(widget.recetteId)),
            icon: const Icon(Icons.add),
            label: const Text('Ajouter une note'),
          ),
        ]);
      },
    );
  }

  Widget _note(NoteJournal n, Carnet carnet, Teintes t) =>
      Column(key: ValueKey(n.id), crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(jourCourt(n.date), style: plume(22, t.rouge))),
          IconButton(
            tooltip: 'Supprimer cette note',
            icon: Icon(Icons.close, size: 20, color: t.discret),
            onPressed: () async {
              if (await confirmer(context,
                  titre: 'Supprimer cette note ?',
                  texte: 'Elle disparaîtra du journal de cette recette.',
                  action: 'Supprimer')) {
                carnet.supprimerNote(n.id);
              }
            },
          ),
        ]),
        if (n.texte.isNotEmpty) Text(n.texte),
        if (n.photo.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: GestureDetector(
              onTap: () => voirPhoto(context, n.photo),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: PhotoCarnet(n.photo, largeur: 280, ajustement: BoxFit.contain),
              ),
            ),
          ),
      ]);
}

class _NouvelleNote extends StatefulWidget {
  const _NouvelleNote(this.recetteId);
  final String recetteId;

  @override
  State<_NouvelleNote> createState() => _NouvelleNoteState();
}

class _NouvelleNoteState extends State<_NouvelleNote> {
  final _texte = TextEditingController();
  DateTime _date = DateTime.now();
  String _photo = '';
  String? _erreur;

  @override
  void dispose() {
    _texte.dispose();
    super.dispose();
  }

  Future<void> _choisirDate() async {
    final d = await showDatePicker(
        context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime.now());
    if (d != null && mounted) setState(() => _date = d);
  }

  Future<void> _choisirPhoto() async {
    final p = await demanderPhotoPrete(context, cote: 800);
    if (p != null && mounted) setState(() => _photo = p.grande);
  }

  void _enregistrer() {
    final texte = _texte.text.trim();
    if (texte.isEmpty && _photo.isEmpty) {
      setState(() => _erreur = 'Écrivez une note ou ajoutez une photo.');
      return;
    }
    CarnetScope.of(context).ajouterNote(NoteJournal(
      recetteId: widget.recetteId,
      date: cleJour(_date),
      texte: texte,
      photo: _photo,
      ajouteLe: DateTime.now().millisecondsSinceEpoch,
    ));
    Navigator.pop(context);
    annoncer('Note ajoutée au journal');
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        OutlinedButton.icon(
          onPressed: _choisirDate,
          icon: const Icon(Icons.event_outlined),
          label: Text(jourLong(_date)),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _texte,
          minLines: 4,
          maxLines: 8,
          maxLength: 2000,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
              hintText: 'Ex. un peu moins de sucre la prochaine fois…', errorText: _erreur, counterText: ''),
        ),
        const SizedBox(height: 10),
        Row(children: [
          if (_photo.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(right: 10), child: PhotoCarnet(_photo, largeur: 80, hauteur: 60)),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _choisirPhoto,
              icon: const Icon(Icons.photo_camera_outlined),
              label: Text(_photo.isEmpty ? 'Photo du plat' : 'Changer la photo'),
            ),
          ),
        ]),
        const SizedBox(height: 16),
        DeuxBoutons(
          gauche: OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          droite: FilledButton(onPressed: _enregistrer, child: const Text('Enregistrer')),
        ),
      ]);
}
