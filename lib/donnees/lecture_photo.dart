/// Lit le texte d'une photo, sur l'appareil lui-même : la photo n'est envoyée
/// nulle part. Android utilise ML Kit, le navigateur utilise Tesseract.
library;

export 'lecture_photo_android.dart' if (dart.library.js_interop) 'lecture_photo_web.dart';
