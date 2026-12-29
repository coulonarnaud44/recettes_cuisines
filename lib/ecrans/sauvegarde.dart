import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../composants/communs.dart';
import '../donnees/carnet.dart';
import '../donnees/sauvegarde.dart';
import '../logique/dates.dart';
import '../logique/texte.dart';

Future<void> ouvrirSauvegarde(BuildContext context) =>
    ouvrirFeuille<void>(context, titre: 'Sauvegarde', contenu: (_) => const _Sauvegarde());

class _Sauvegarde extends StatefulWidget {
  const _Sauvegarde();

  @override
  State<_Sauvegarde> createState() => _SauvegardeState();
}

class _SauvegardeState extends State<_Sauvegarde> {
  bool _occupe = false;
  String _etat = '';

  Future<void> _faire(String pendant, Future<String> Function() travail) async {
    setState(() {
      _occupe = true;
      _etat = pendant;
    });
    String fin;
    try {
      fin = await travail();
    } on FormatException {
      fin = "Ce fichier n'est pas une sauvegarde du carnet.";
    } on Object catch (e) {
      debugPrint('Sauvegarde : $e');
      fin = "L'opération n'a pas abouti. Vérifiez la connexion et réessayez.";
    }
    if (!mounted) return;
    setState(() {
      _occupe = false;
      _etat = fin;
    });
  }

  Future<String> _telecharger(Carnet carnet) async {
    final octets = await creerSauvegarde(carnet.depot);
    final chemin = await FilePicker.saveFile(
        fileName: nomFichierSauvegarde(), bytes: octets, mimeType: 'application/json');
    // Dans un navigateur le fichier part aux téléchargements, sans chemin en retour
    return chemin == null && !kIsWeb ? 'Sauvegarde annulée.' : 'Sauvegarde enregistrée.';
  }

  Future<String> _restaurer(Carnet carnet) async {
    final fichier = await FilePicker.pickFile();
    if (fichier == null || !mounted) return '';
    final s = Sauvegarde.lire(await fichier.readAsBytes());
    if (!mounted) return '';
    final date = s.date == null ? '' : ' du ${jourCourt(cleJour(s.date!))}';
    final accord = await confirmer(context,
        titre: 'Restaurer la sauvegarde ?',
        texte: '${pluriel(s.nombreRecettes, 'recette')}$date. Les autres recettes du carnet sont gardées ; '
            'celles qui existent déjà sont remplacées par la version du fichier.',
        action: 'Restaurer');
    if (!accord) return 'Restauration annulée.';
    await s.restaurer(carnet.depot);
    return s.nombreRecettes > 1
        ? '${s.nombreRecettes} recettes restaurées.'
        : '${s.nombreRecettes} recette restaurée.';
  }

  @override
  Widget build(BuildContext context) {
    final carnet = CarnetScope.of(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Indication('Un fichier avec toutes les recettes, les photos, le planning et le journal. '
          'Rangez-le en lieu sûr, par exemple sur le Synology.'),
      const SizedBox(height: 14),
      FilledButton.icon(
        onPressed: _occupe ? null : () => _faire('Préparation du fichier…', () => _telecharger(carnet)),
        icon: const Icon(Icons.download_outlined),
        label: Text('Télécharger (${pluriel(carnet.recettes.length, 'recette')})'),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: _occupe ? null : () => _faire('Restauration en cours…', () => _restaurer(carnet)),
        icon: const Icon(Icons.upload_file_outlined),
        label: const Text('Restaurer depuis un fichier'),
      ),
      const SizedBox(height: 10),
      Indication(_etat),
      const SizedBox(height: 10),
      OutlinedButton(onPressed: () => Navigator.pop(context), child: const Text('Fermer')),
    ]);
  }
}
