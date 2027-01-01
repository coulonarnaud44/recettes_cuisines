import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:recettes_des_coulons/appli.dart';

void main() {
  test("la version affichée est celle de l'APK", () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(RegExp(r'^version: ([\d.]+)\+', multiLine: true).firstMatch(pubspec)?[1], versionAppli);
  });
}
