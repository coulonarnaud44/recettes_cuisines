import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Photo prête à enregistrer : la grande pour la fiche, la vignette pour la
/// liste, toutes deux en « data:image/jpeg;base64,… ».
typedef PhotoPrete = ({String grande, String vignette});

const _entete = 'data:image/jpeg;base64,';

/// Une fiche Firestore est limitée à 1 Mo : on reste loin en dessous.
const _tailleMax = 260 * 1024;

/// Réduit une photo. Lève [FormatException] si ce n'est pas une image lisible.
Future<PhotoPrete> preparerPhoto(Uint8List octets, {int cote = 1100}) =>
    compute(_preparer, (octets, cote));

PhotoPrete _preparer((Uint8List, int) entree) {
  final (octets, cote) = entree;
  img.Image? lue;
  try {
    lue = img.decodeImage(octets);
  } on Object {
    lue = null;
  }
  if (lue == null) throw const FormatException('Image illisible');
  var image = img.bakeOrientation(lue);
  if (image.width > cote || image.height > cote) {
    image = image.width >= image.height
        ? img.copyResize(image, width: cote, interpolation: img.Interpolation.average)
        : img.copyResize(image, height: cote, interpolation: img.Interpolation.average);
  }
  var qualite = 78;
  var jpeg = img.encodeJpg(image, quality: qualite);
  while (jpeg.length > _tailleMax && qualite > 35) {
    qualite -= 12;
    jpeg = img.encodeJpg(image, quality: qualite);
  }
  final petite = img.copyResizeCropSquare(image, size: 168, interpolation: img.Interpolation.average);
  return (
    grande: _entete + base64Encode(jpeg),
    vignette: _entete + base64Encode(img.encodeJpg(petite, quality: 70)),
  );
}

/// Octets d'une photo enregistrée, ou null si elle est absente ou abîmée.
Uint8List? octetsPhoto(String donnees) {
  final m = RegExp(r'^data:image/(?:jpeg|png|webp);base64,').firstMatch(donnees);
  if (m == null) return null;
  try {
    return base64Decode(donnees.substring(m.end));
  } on FormatException {
    return null;
  }
}
