import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../donnees/photos.dart';
import '../theme.dart';

final cleMessages = GlobalKey<ScaffoldMessengerState>();

/// Petit message en bas de l'écran, avec une action facultative (« Annuler »).
void annoncer(String texte, {String? action, VoidCallback? surAction}) {
  cleMessages.currentState
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(texte),
      persist: false,
      duration: Duration(seconds: action == null ? 3 : 5),
      action: action == null ? null : SnackBarAction(label: action, onPressed: surAction!),
    ));
}

/// Centre le contenu et limite sa largeur sur tablette et ordinateur.
class Colonne extends StatelessWidget {
  const Colonne({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
      heightFactor: 1,
      child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: child));
}

/// Bande de nappe à carreaux vichy, avec un bord festonné si demandé.
class Nappe extends StatelessWidget {
  const Nappe({super.key, required this.hauteur, this.festons = false});
  final double hauteur;
  final bool festons;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(size: Size(double.infinity, hauteur), painter: _Vichy(festons)),
      );
}

class _Vichy extends CustomPainter {
  const _Vichy(this.festons);
  final bool festons;
  static const _carreau = 7.0;

  @override
  void paint(Canvas canvas, Size taille) {
    final fond = Offset.zero & taille;
    canvas.save();
    if (festons) {
      final n = (taille.width / 28).ceil(), l = taille.width / n, droit = taille.height - l / 2;
      final bord = Path()..addRect(Rect.fromLTWH(0, 0, taille.width, droit + .5));
      for (var i = 0; i < n; i++) {
        bord.addOval(Rect.fromLTWH(i * l, droit - l / 2, l, l));
      }
      canvas.clipPath(bord);
    } else {
      canvas.clipRect(fond);
    }
    canvas.drawRect(fond, Paint()..color = Teintes.carnet.papier);
    // Deux trames à moitié transparentes : leur croisement donne le carreau foncé
    final trame = Paint()..color = Teintes.carnet.rouge.withValues(alpha: 0.45);
    for (var x = 0.0; x < taille.width; x += _carreau * 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, _carreau, taille.height), trame);
    }
    for (var y = 0.0; y < taille.height; y += _carreau * 2) {
      canvas.drawRect(Rect.fromLTWH(0, y, taille.width, _carreau), trame);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Vichy ancien) => ancien.festons != festons;
}

/// Fiche en carton avec sa bande de nappe en haut.
class Papier extends StatelessWidget {
  const Papier({super.key, required this.child, this.marge = const EdgeInsets.all(18), this.nappe = true});
  final Widget child;
  final EdgeInsets marge;
  final bool nappe;

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: t.papier,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: t.bord),
        boxShadow: const [BoxShadow(color: Color(0x1F6E4A1A), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (nappe) const Nappe(hauteur: 21),
            Padding(padding: marge, child: child),
          ],
        ),
      ),
    );
  }
}

/// Photo enregistrée. Les octets ne sont décodés qu'une fois, pas à chaque
/// rafraîchissement de l'écran.
class PhotoCarnet extends StatefulWidget {
  const PhotoCarnet(this.donnees, {super.key, this.largeur, this.hauteur, this.ajustement = BoxFit.cover, this.siVide});
  final String donnees;
  final double? largeur;
  final double? hauteur;
  final BoxFit ajustement;
  final Widget? siVide;

  @override
  State<PhotoCarnet> createState() => _PhotoCarnetState();
}

class _PhotoCarnetState extends State<PhotoCarnet> {
  Uint8List? _octets;

  @override
  void initState() {
    super.initState();
    _octets = octetsPhoto(widget.donnees);
  }

  @override
  void didUpdateWidget(PhotoCarnet ancien) {
    super.didUpdateWidget(ancien);
    if (ancien.donnees != widget.donnees) _octets = octetsPhoto(widget.donnees);
  }

  @override
  Widget build(BuildContext context) {
    final vide = widget.siVide ?? const SizedBox.shrink();
    if (_octets == null) return vide;
    return Image.memory(
      _octets!,
      width: widget.largeur,
      height: widget.hauteur,
      fit: widget.ajustement,
      gaplessPlayback: true,
      errorBuilder: (_, _, _) => vide,
    );
  }
}

/// Photo collée au ruban adhésif.
class Polaroid extends StatelessWidget {
  const Polaroid({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Transform.rotate(
        angle: -0.026,
        child: Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 9),
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [BoxShadow(color: Color(0x40000000), blurRadius: 6, offset: Offset(0, 2))],
              ),
              child: child,
            ),
            Positioned(
              top: -11,
              child: Transform.rotate(
                  angle: -0.05, child: Container(width: 76, height: 22, color: Teintes.de(context).ruban)),
            ),
          ],
        ),
      );
}

/// Champ de saisie avec son nom au-dessus et une aide facultative dessous.
class Champ extends StatelessWidget {
  const Champ({super.key, required this.nom, required this.child, this.aide});
  final String nom;
  final Widget child;
  final String? aide;

  @override
  Widget build(BuildContext context) {
    final t = Teintes.de(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(nom, style: corps(14, t.encre, graisse: 600)),
      const SizedBox(height: 5),
      child,
      if (aide != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(aide!, style: corps(13, t.discret))),
    ]);
  }
}

/// Fenêtre qui monte du bas, avec son titre à la plume.
Future<T?> ouvrirFeuille<T>(BuildContext context, {required String titre, required WidgetBuilder contenu}) =>
    showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(titre, style: plume(33, Teintes.de(context).rouge)),
              const SizedBox(height: 8),
              contenu(context),
            ],
          ),
        ),
      ),
    );

/// Demande une confirmation ; vrai si l'utilisateur accepte.
Future<bool> confirmer(
  BuildContext context, {
  required String titre,
  required String texte,
  required String action,
  String refus = 'Annuler',
  bool danger = true,
}) async =>
    await ouvrirFeuille<bool>(
      context,
      titre: titre,
      contenu: (context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(texte, style: corps(15, Teintes.de(context).discret)),
        const SizedBox(height: 16),
        DeuxBoutons(
          gauche: OutlinedButton(onPressed: () => Navigator.pop(context, false), child: Text(refus)),
          droite: FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: Teintes.de(context).rouge) : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(action, textAlign: TextAlign.center),
          ),
        ),
      ]),
    ) ??
    false;

class DeuxBoutons extends StatelessWidget {
  const DeuxBoutons({super.key, required this.gauche, required this.droite});
  final Widget gauche;
  final Widget droite;

  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(child: gauche),
        const SizedBox(width: 10),
        Expanded(child: droite),
      ]);
}

/// Phrase d'aide ou d'état vide.
class Indication extends StatelessWidget {
  const Indication(this.texte, {super.key, this.centre = false});
  final String texte;
  final bool centre;

  @override
  Widget build(BuildContext context) => Text(texte,
      textAlign: centre ? TextAlign.center : TextAlign.start, style: corps(15, Teintes.de(context).discret));
}

/// Libellé court qui rétrécit au lieu d'être coupé quand la police est agrandie.
class UneLigne extends StatelessWidget {
  const UneLigne(this.texte, {super.key, this.style});
  final String texte;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(texte, maxLines: 1, style: style));
}
