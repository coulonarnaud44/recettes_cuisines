import 'package:flutter/material.dart';

/// Couleurs du carnet : papier crème, encre bleue, rouge de marge.
class Teintes {
  const Teintes._({
    required this.fond,
    required this.papier,
    required this.encre,
    required this.discret,
    required this.bleu,
    required this.surBleu,
    required this.rouge,
    required this.trait,
    required this.bord,
    required this.ruban,
  });

  final Color fond, papier, encre, discret, bleu, surBleu, rouge, trait, bord, ruban;

  static const or = Color(0xFFC9932B);

  static const clair = Teintes._(
    fond: Color(0xFFF3EAD8),
    papier: Color(0xFFFFFBF3),
    encre: Color(0xFF2B241C),
    discret: Color(0xFF75685A),
    bleu: Color(0xFF27457A),
    surBleu: Color(0xFFFFFBF3),
    rouge: Color(0xFFA8402B),
    trait: Color(0xFFE2D6C0),
    bord: Color(0xFFCDBD9F),
    ruban: Color(0xBFD6BA80),
  );

  static const sombre = Teintes._(
    fond: Color(0xFF1B1713),
    papier: Color(0xFF27211B),
    encre: Color(0xFFEFE5D2),
    discret: Color(0xFFB3A58F),
    bleu: Color(0xFFA4BDEA),
    surBleu: Color(0xFF16130F),
    rouge: Color(0xFFE48D76),
    trait: Color(0xFF3D352B),
    bord: Color(0xFF57493A),
    ruban: Color(0x99AA8C5A),
  );

  static Teintes de(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? sombre : clair;
}

/// Titre à la plume.
TextStyle plume(double taille, Color couleur) => TextStyle(
      fontFamily: 'Caveat',
      fontSize: taille,
      height: 1.1,
      color: couleur,
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation('wght', 700)],
    );

/// Texte courant. Lora est une police variable : la graisse se règle par son
/// axe, `fontWeight` seul ne changerait rien.
TextStyle corps(double taille, Color couleur, {int graisse = 400}) => TextStyle(
      fontFamily: 'Lora',
      fontSize: taille,
      height: 1.45,
      color: couleur,
      fontWeight: FontWeight.values[graisse ~/ 100 - 1],
      fontVariations: [FontVariation('wght', graisse.toDouble())],
    );

ThemeData themeCarnet(Brightness clarte) {
  final t = clarte == Brightness.dark ? Teintes.sombre : Teintes.clair;
  final forme = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  final texteBouton = corps(15, t.encre, graisse: 600).copyWith(height: 1.2);
  OutlineInputBorder bord(Color c, double l) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c, width: l));
  const marge = EdgeInsets.symmetric(horizontal: 16, vertical: 10);
  return ThemeData(
    brightness: clarte,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Teintes.clair.bleu,
      brightness: clarte,
      primary: t.bleu,
      onPrimary: t.surBleu,
      error: t.rouge,
      surface: t.fond,
      onSurface: t.encre,
      onSurfaceVariant: t.discret,
      outline: t.bord,
    ),
    scaffoldBackgroundColor: t.fond,
    fontFamily: 'Lora',
    textTheme: TextTheme(
      bodyLarge: corps(16, t.encre),
      bodyMedium: corps(16, t.encre),
      bodySmall: corps(13, t.discret),
      titleMedium: corps(16, t.encre, graisse: 600),
      labelLarge: texteBouton,
    ),
    dividerTheme: DividerThemeData(color: t.trait, thickness: 1, space: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: t.fond,
      surfaceTintColor: Colors.transparent,
      foregroundColor: t.encre,
      titleTextStyle: corps(16, t.encre, graisse: 600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 48),
        padding: marge,
        shape: forme,
        textStyle: texteBouton,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(44, 46),
        padding: marge,
        shape: forme,
        foregroundColor: t.encre,
        backgroundColor: t.papier,
        side: BorderSide(color: t.bord, width: 1.5),
        textStyle: texteBouton,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: t.encre, shape: forme, textStyle: texteBouton),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: t.papier,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      hintStyle: corps(16, t.discret),
      labelStyle: corps(15, t.discret),
      enabledBorder: bord(t.bord, 1.5),
      focusedBorder: bord(t.bleu, 2),
      errorBorder: bord(t.rouge, 1.5),
      focusedErrorBorder: bord(t.rouge, 2),
      errorStyle: corps(13, t.rouge),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: t.papier,
      selectedColor: t.encre,
      side: BorderSide(color: t.bord),
      shape: const StadiumBorder(),
      showCheckmark: false,
      // Seule la couleur peut dépendre de l'état dans une pastille
      labelStyle: corps(
          14, WidgetStateColor.resolveWith((e) => e.contains(WidgetState.selected) ? t.fond : t.encre),
          graisse: 600),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.encre,
      contentTextStyle: corps(14, t.fond),
      actionTextColor: clarte == Brightness.dark ? Teintes.clair.bleu : Teintes.sombre.bleu,
      shape: forme,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: t.fond,
      surfaceTintColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 600),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.papier,
      surfaceTintColor: Colors.transparent,
      indicatorColor: t.bleu.withValues(alpha: 0.14),
      iconTheme: WidgetStateProperty.resolveWith(
          (e) => IconThemeData(color: e.contains(WidgetState.selected) ? t.bleu : t.discret)),
      labelTextStyle: WidgetStateProperty.resolveWith((e) =>
          corps(12, e.contains(WidgetState.selected) ? t.bleu : t.discret, graisse: 600)),
    ),
  );
}
