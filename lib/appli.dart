import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'composants/bulles_minuteurs.dart';
import 'composants/communs.dart';
import 'theme.dart';

/// Glisser à la souris, pour l'étape par étape sur ordinateur.
class _Defilement extends MaterialScrollBehavior {
  const _Defilement();
  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}

class Appli extends StatelessWidget {
  const Appli({super.key, required this.accueil});
  final Widget accueil;

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Recettes des Coulons',
        debugShowCheckedModeBanner: false,
        scaffoldMessengerKey: cleMessages,
        scrollBehavior: const _Defilement(),
        theme: themeCarnet(Brightness.light),
        darkTheme: themeCarnet(Brightness.dark),
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, enfant) => Stack(children: [
          enfant!,
          Positioned(
            top: MediaQuery.paddingOf(context).top + 60,
            right: 10,
            child: const BullesMinuteurs(),
          ),
        ]),
        home: accueil,
      );
}
