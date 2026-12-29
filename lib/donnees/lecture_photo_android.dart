import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';

Future<String> lireTextePhoto(XFile photo) async {
  final lecteur = TextRecognizer();
  try {
    final resultat = await lecteur.processImage(InputImage.fromFilePath(photo.path));
    return resultat.blocks.map((b) => b.lines.map((l) => l.text).join('\n')).join('\n\n');
  } finally {
    await lecteur.close();
  }
}
