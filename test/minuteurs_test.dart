import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recettes_des_coulons/donnees/alarmes.dart';
import 'package:recettes_des_coulons/logique/minuteurs.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Alarmes extends Alarmes {
  final posees = <String>[];
  @override
  bool get disponibles => true;
  @override
  Future<void> demanderAutorisation() async {}
  @override
  Future<void> programmer(List<({String texte, DateTime fin})> m) async => posees.addAll(m.map((e) => e.texte));
  @override
  Future<void> annulerTout() async => posees.clear();
}

void main() {
  testWidgets('alarme Android en arrière-plan, sonnerie de l\'appli à l\'écran', (t) async {
    final fin = DateTime.now().add(const Duration(minutes: 3)).millisecondsSinceEpoch;
    final vieux = DateTime.now().subtract(const Duration(hours: 3)).millisecondsSinceEpoch;
    SharedPreferences.setMockInitialValues({
      'minuteurs': ['{"texte":"3 min","fin":$fin}', '{"texte":"vieux","fin":$vieux}', 'abîmé'],
    });
    var sonneries = 0;
    final alarmes = _Alarmes();
    Minuteurs.sonnerie = () async => sonneries++;
    Minuteurs.garderEcranAllume = (_) async {};
    Minuteurs.alarmes = alarmes;
    final m = Minuteurs.instance;
    await m.demarrer();
    expect(m.actifs.map((e) => e.texte), ['3 min'], reason: 'repris après fermeture ; les vieux sont oubliés');

    m.lancer(Duration.zero, 'court');
    await t.pump(const Duration(seconds: 1));
    expect(sonneries, 1);
    m.arreter(m.actifs.last);

    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(alarmes.posees, ['3 min'], reason: 'programmée une seule fois');

    // Android sonne à la place de l'appli, sauf si les notifications sont refusées
    alarmes.enCharge = true;
    m.lancer(Duration.zero, 'en poche');
    await t.pump(const Duration(seconds: 1));
    expect(sonneries, 1);
    alarmes.enCharge = false;
    await t.pump(const Duration(seconds: 1));
    expect(sonneries, 2);
    m.arreter(m.actifs.last);

    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(alarmes.posees, isEmpty);

    m.prolonger(m.actifs.single, const Duration(minutes: 1));
    expect(m.actifs.single.reste.inSeconds, greaterThan(200));
    m.arreter(m.actifs.single);
    await t.pump();
    expect((await SharedPreferences.getInstance()).getStringList('minuteurs'), isEmpty);
  });
}
