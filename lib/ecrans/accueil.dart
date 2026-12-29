import 'package:flutter/material.dart';

import '../donnees/carnet.dart';
import 'courses.dart';
import 'liste.dart';
import 'planning.dart';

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
          child: IndexedStack(index: _onglet, children: [
            EcranListe(surCompte: widget.surCompte),
            const EcranPlanning(),
            const EcranCourses(),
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
