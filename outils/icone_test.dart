// Fabrique l'icône de l'appli :
//   flutter test outils/icone_test.dart && dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:recettes_des_coulons/theme.dart';

/// Une marmite rouge sur papier crème, avec un cœur.
void _dessiner(Canvas c, double echelle) {
  const t = Teintes.carnet;
  c.translate(512, 512);
  c.scale(echelle);
  final plein = Paint()..color = t.rouge;
  final trait = Paint()
    ..color = t.rouge
    ..style = PaintingStyle.stroke
    ..strokeWidth = 44
    ..strokeCap = StrokeCap.round;
  RRect boite(double g, double h, double d, double b, double r) =>
      RRect.fromLTRBR(g, h, d, b, Radius.circular(r));
  c.drawLine(const Offset(-300, 10), const Offset(300, 10), trait); // anses
  c.drawRRect(
      RRect.fromLTRBAndCorners(-235, -60, 235, 270,
          bottomLeft: const Radius.circular(110), bottomRight: const Radius.circular(110)),
      plein);
  c.drawRRect(boite(-265, -130, 265, -80, 25), plein); // couvercle
  c.drawRRect(boite(-45, -190, 45, -120, 28), plein);
  for (final x in const [-120.0, 0.0, 120.0]) {
    // vapeur
    c.drawPath(
        Path()
          ..moveTo(x, -230)
          ..cubicTo(x - 45, -270, x + 45, -310, x, -350),
        trait
          ..strokeWidth = 26
          ..color = t.vert);
  }
  c.drawPath(
      Path()
        ..moveTo(0, 205)
        ..cubicTo(-190, 80, -110, -20, 0, 55)
        ..cubicTo(110, -20, 190, 80, 0, 205),
      Paint()..color = t.papier);
}

void main() {
  for (final (nom, fond, echelle) in [('icone', Teintes.carnet.fond, 1.2), ('icone_avant', null, 0.85)]) {
    testWidgets(nom, (t) async {
      await t.runAsync(() async {
        final e = ui.PictureRecorder();
        final c = Canvas(e);
        if (fond != null) c.drawPaint(Paint()..color = fond);
        _dessiner(c, echelle);
        final png = await (await e.endRecording().toImage(1024, 1024)).toByteData(format: ui.ImageByteFormat.png);
        File('icone/$nom.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    });
  }
}
