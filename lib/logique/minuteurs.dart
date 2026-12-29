import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

class Minuteur {
  Minuteur(this.texte, this.fin);

  final String texte;
  final DateTime fin;
  bool sonne = false;
  int _rappels = 0;

  Duration get reste {
    final r = fin.difference(DateTime.now());
    return r.isNegative ? Duration.zero : r;
  }
}

/// Minuteurs de cuisine, visibles sur tous les écrans.
///
/// L'heure de fin est retenue, pas un décompte : le temps affiché reste juste
/// même si l'appareil a ralenti l'appli.
class Minuteurs extends ChangeNotifier {
  Minuteurs._();
  static final instance = Minuteurs._();

  /// Remplacés dans les tests, qui n'ont ni haut-parleur ni écran.
  static Future<void> Function() sonnerie = _sonner;
  static Future<void> Function(bool) garderEcranAllume = _ecran;
  static AudioPlayer? _lecteur;

  final List<Minuteur> actifs = [];
  Timer? _battement;
  bool _modeCuisine = false;

  /// L'écran reste allumé pendant l'étape par étape.
  set modeCuisine(bool actif) {
    _modeCuisine = actif;
    _majEcran();
  }

  void lancer(Duration duree, String texte) {
    actifs.add(Minuteur(texte, DateTime.now().add(duree)));
    _battement ??= Timer.periodic(const Duration(seconds: 1), (_) => _battre());
    _majEcran();
    notifyListeners();
  }

  void arreter(Minuteur m) {
    actifs.remove(m);
    if (actifs.isEmpty) {
      _battement?.cancel();
      _battement = null;
    }
    _majEcran();
    notifyListeners();
  }

  void _battre() {
    for (final m in actifs) {
      final depuis = DateTime.now().difference(m.fin).inSeconds;
      if (depuis < 0) continue;
      m.sonne = true;
      // Sonne à la fin, puis toutes les 8 s pendant 2 minutes
      if (depuis >= m._rappels * 8 && m._rappels < 15) {
        m._rappels = depuis ~/ 8 + 1;
        unawaited(sonnerie());
      }
    }
    notifyListeners();
  }

  /// Un minuteur en cours garde aussi l'écran allumé : en veille, le téléphone
  /// peut suspendre l'appli et la sonnerie serait en retard.
  void _majEcran() => unawaited(garderEcranAllume(_modeCuisine || actifs.isNotEmpty));

  static Future<void> _ecran(bool allume) async {
    try {
      await WakelockPlus.toggle(enable: allume);
    } on Object catch (e) {
      debugPrint('Écran non maintenu allumé : $e'); // certains navigateurs refusent
    }
  }

  static Future<void> _sonner() async {
    unawaited(HapticFeedback.vibrate());
    try {
      final lecteur = _lecteur ??= AudioPlayer();
      await lecteur.stop();
      await lecteur.play(AssetSource('sons/minuteur.wav'));
    } on Object catch (e) {
      debugPrint('Sonnerie non jouée : $e');
    }
  }
}
