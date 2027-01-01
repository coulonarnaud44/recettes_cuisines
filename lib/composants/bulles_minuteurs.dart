import 'package:flutter/material.dart';

import '../logique/minuteurs.dart';
import '../theme.dart';

String _affichage(Duration d) {
  // Arrondi au-dessus : 0:00 ne s'affiche qu'à la fin
  final s = (d.inMilliseconds / 1000).ceil();
  String deux(int n) => n.toString().padLeft(2, '0');
  final h = s ~/ 3600, m = s ~/ 60 % 60;
  return h > 0 ? '$h:${deux(m)}:${deux(s % 60)}' : '$m:${deux(s % 60)}';
}

/// Minuteurs en cours, posés en haut à droite de tous les écrans.
class BullesMinuteurs extends StatelessWidget {
  const BullesMinuteurs({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Minuteurs.instance,
        builder: (context, _) {
          final t = Teintes.de(context);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final m in Minuteurs.instance.actifs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Material(
                    color: m.sonne ? t.rouge : t.beurre,
                    elevation: 4,
                    shape: const StadiumBorder(),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 14, right: 2),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.timer_outlined, size: 18, color: m.sonne ? t.papier : t.encre),
                        const SizedBox(width: 6),
                        Text(
                          m.sonne ? "C'est l'heure ! (${m.texte})" : _affichage(m.reste),
                          style: corps(15, m.sonne ? t.papier : t.encre, graisse: 600)
                              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                        ),
                        Semantics(
                          button: true,
                          label: 'Ajouter une minute',
                          excludeSemantics: true,
                          child: InkResponse(
                            onTap: () => Minuteurs.instance.prolonger(m, const Duration(minutes: 1)),
                            child: Padding(
                                padding: const EdgeInsets.all(11),
                                child: Text('+1', style: corps(14, m.sonne ? t.papier : t.encre, graisse: 600).copyWith(height: 1.2))),
                          ),
                        ),
                        Semantics(
                          button: true,
                          label: 'Arrêter le minuteur',
                          child: InkResponse(
                            onTap: () => Minuteurs.instance.arreter(m),
                            child: Padding(
                                padding: const EdgeInsets.all(11), child: Icon(Icons.close, size: 20, color: m.sonne ? t.papier : t.encre)),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
            ],
          );
        },
      );
}
