import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../donnees/alarmes.dart';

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
/// même si l'appareil a ralenti l'appli. Appli à l'écran, c'est elle qui sonne ;
/// en arrière-plan ou téléphone verrouillé, c'est une alarme Android.
class Minuteurs extends ChangeNotifier with WidgetsBindingObserver {
  Minuteurs._();
  static final instance = Minuteurs._();

  /// Remplacés dans les tests, qui n'ont ni haut-parleur, ni écran, ni Android.
  static Future<void> Function() sonnerie = _sonner;
  static Future<void> Function(bool) garderEcranAllume = _ecran;
  static Alarmes alarmes = Alarmes();
  static AudioPlayer? _lecteur;
  static const _cle = 'minuteurs';

  final List<Minuteur> actifs = [];
  Timer? _battement;
  bool _modeCuisine = false;
  bool _arrierePlan = false;

  /// Reprend les minuteurs en cours si Android avait fermé l'appli.
  Future<void> demarrer() async {
    WidgetsBinding.instance.addObserver(this);
    await alarmes.annulerTout();
    final prefs = await SharedPreferences.getInstance();
    final limite = DateTime.now().subtract(const Duration(minutes: 10));
    for (final l in prefs.getStringList(_cle) ?? const <String>[]) {
      try {
        final d = jsonDecode(l) as Map<String, dynamic>;
        final fin = DateTime.fromMillisecondsSinceEpoch(d['fin'] as int);
        if (fin.isAfter(limite)) actifs.add(Minuteur(d['texte'] as String, fin));
      } on Object {
        continue; // ligne abîmée : on l'oublie
      }
    }
    if (actifs.isNotEmpty) _changement();
  }

  /// L'écran reste allumé pendant l'étape par étape.
  set modeCuisine(bool actif) {
    _modeCuisine = actif;
    _majEcran();
  }

  void lancer(Duration duree, String texte) {
    actifs.add(Minuteur(texte, DateTime.now().add(duree)));
    unawaited(alarmes.demanderAutorisation());
    _changement();
  }

  /// Ajoute du temps ; un minuteur qui sonne repart de maintenant.
  void prolonger(Minuteur m, Duration duree) {
    final i = actifs.indexOf(m);
    if (i < 0) return;
    final depart = m.sonne ? DateTime.now() : m.fin;
    actifs[i] = Minuteur(m.texte, depart.add(duree));
    unawaited(_taire());
    _changement();
  }

  void arreter(Minuteur m) {
    actifs.remove(m);
    unawaited(_taire());
    _changement();
  }

  void _changement() {
    if (actifs.isEmpty) {
      _battement?.cancel();
      _battement = null;
    } else {
      _battement ??= Timer.periodic(const Duration(seconds: 1), (_) => _battre());
    }
    _majEcran();
    unawaited(_retenir());
    notifyListeners();
  }

  Future<void> _retenir() async {
    final lignes = [
      for (final m in actifs) jsonEncode({'texte': m.texte, 'fin': m.fin.millisecondsSinceEpoch}),
    ];
    await (await SharedPreferences.getInstance()).setStringList(_cle, lignes);
  }

  void _battre() {
    for (final m in actifs) {
      final depuis = DateTime.now().difference(m.fin).inSeconds;
      if (depuis < 0) continue;
      m.sonne = true;
      if (_arrierePlan && alarmes.enCharge) continue; // l'alarme Android s'en charge
      // Sonne à la fin, puis toutes les 8 s pendant 2 minutes
      if (depuis >= m._rappels * 8 && m._rappels < 15) {
        m._rappels = depuis ~/ 8 + 1;
        unawaited(sonnerie());
      }
    }
    notifyListeners();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_arrierePlan) return;
      _arrierePlan = false;
      unawaited(alarmes.annulerTout());
    } else if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      if (_arrierePlan) return;
      _arrierePlan = true;
      unawaited(alarmes.programmer([for (final m in actifs) if (!m.sonne) (texte: m.texte, fin: m.fin)]));
    }
  }

  void _majEcran() => unawaited(garderEcranAllume(_modeCuisine || actifs.isNotEmpty));

  static Future<void> _ecran(bool allume) async {
    try {
      await WakelockPlus.toggle(enable: allume);
    } on Object catch (e) {
      debugPrint('Écran non maintenu allumé : $e'); // certains navigateurs refusent
    }
  }

  static Future<void> _taire() async {
    try {
      await _lecteur?.stop();
    } on Object catch (e) {
      debugPrint('Sonnerie non arrêtée : $e');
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
