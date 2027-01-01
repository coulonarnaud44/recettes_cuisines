import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'composants/bulles_minuteurs.dart';
import 'composants/communs.dart';
import 'theme.dart';

/// Version affichée dans l'appli, la même que dans `pubspec.yaml` (vérifié par
/// un test).
const versionAppli = '1.2.1';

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
        theme: themeCarnet(),
        locale: const Locale('fr'),
        supportedLocales: const [Locale('fr')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, enfant) => Stack(children: [
          // Icônes foncées dans la barre du téléphone, même en mode sombre
          AnnotatedRegion(
            value: SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent, systemNavigationBarColor: Teintes.carnet.papier),
            child: enfant!,
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 60,
            right: 10,
            child: const BullesMinuteurs(),
          ),
        ]),
        home: accueil,
      );
}
