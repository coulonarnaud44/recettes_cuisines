import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../donnees/photos.dart';
import 'communs.dart';

/// Demande une photo (appareil ou galerie). Renvoie null si on renonce.
///
/// Dans un navigateur, c'est lui qui propose l'appareil photo ou les fichiers.
Future<XFile?> demanderPhoto(BuildContext context, {double cote = 1600}) async {
  final source = kIsWeb
      ? ImageSource.gallery
      : await ouvrirFeuille<ImageSource>(
          context,
          titre: 'Une photo',
          contenu: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context, ImageSource.camera),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Prendre une photo'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.pop(context, ImageSource.gallery),
              icon: const Icon(Icons.photo_library_outlined),
              label: const Text('Choisir dans la galerie'),
            ),
          ]),
        );
  if (source == null) return null;
  try {
    return await ImagePicker().pickImage(source: source, maxWidth: cote, maxHeight: cote, imageQuality: 90);
  } on Exception catch (e) {
    debugPrint('Photo non obtenue : $e');
    annoncer("La photo n'a pas pu être ouverte.");
    return null;
  }
}

/// Demande une photo et la réduit, prête à enregistrer.
Future<PhotoPrete?> demanderPhotoPrete(BuildContext context, {int cote = 1100}) async {
  final fichier = await demanderPhoto(context);
  if (fichier == null) return null;
  try {
    return await preparerPhoto(await fichier.readAsBytes(), cote: cote);
  } on FormatException {
    annoncer("Cette photo n'a pas pu être lue. Essayez une image JPEG ou PNG.");
    return null;
  }
}
