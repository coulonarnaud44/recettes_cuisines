import 'package:flutter/material.dart';

import '../composants/communs.dart';
import '../donnees/carnet.dart';
import '../donnees/partage_recu.dart';
import 'courses.dart';
import 'formulaire.dart';
import 'liste.dart';
import 'planning.dart';
import 'transfert.dart';

/// Les trois onglets : recettes, planning et courses.
class Accueil extends StatefulWidget {
  const Accueil({super.key, this.surCompte});

  /// Ouvre la gestion du compte ; absent en mode essai.
  final void Function(BuildContext)? surCompte;

  @override
  State<Accueil> createState() => _AccueilState();
}

class _AccueilState extends State<Accueil> {
  int _onglet = 0;

  @override
  void initState() {
    super.initState();
    PartageRecu.ecouter((texte) {
      if (!mounted) return;
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => Formulaire(aImporter: texte)));
    });
    if (widget.surCompte != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => proposerTransfert(context));
    }
  }

  @override
  void dispose() {
    PartageRecu.arreter();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final aAcheter = CarnetScope.of(context).articles.where((a) => !a.coche).length;
    return PopScope(
      canPop: _onglet == 0,
      onPopInvokedWithResult: (parti, _) {
        if (!parti) setState(() => _onglet = 0);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(children: [
            const Nappe(hauteur: 26, festons: true),
            Expanded(
              child: IndexedStack(index: _onglet, children: [
                EcranListe(surCompte: widget.surCompte),
                const EcranPlanning(),
                const EcranCourses(),
              ]),
            ),
          ]),
        ),
        bottomNavigationBar: NavigationBar(
          height: 68,
          selectedIndex: _onglet,
          onDestinationSelected: (i) {
            FocusManager.instance.primaryFocus?.unfocus();
            setState(() => _onglet = i);
          },
          destinations: [
            const NavigationDestination(icon: Icon(Icons.menu_book_outlined), label: 'Recettes'),
            const NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Planning'),
            NavigationDestination(
              icon: Badge(
                isLabelVisible: aAcheter > 0,
                label: Text('$aAcheter'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              label: 'Courses',
            ),
          ],
        ),
      ),
    );
  }
}
