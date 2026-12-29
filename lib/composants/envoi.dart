import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import 'communs.dart';

Future<void> copier(String texte, String reussite) async {
  try {
    await Clipboard.setData(ClipboardData(text: texte));
    annoncer(reussite);
  } on Exception {
    annoncer("La copie n'est pas possible ici.");
  }
}

/// Ouvre la fenêtre de partage du téléphone (messages, mail…). Sur ordinateur,
/// elle manque souvent : le texte est alors copié.
Future<void> envoyer(String texte, {required String sujet}) async {
  final telephone = defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS;
  if (telephone) {
    try {
      final r = await SharePlus.instance.share(ShareParams(text: texte, subject: sujet));
      if (r.status != ShareResultStatus.unavailable) return;
    } on Exception catch (e) {
      debugPrint('Partage : $e');
    }
  }
  await copier(texte, 'Texte copié, à coller dans un message');
}
