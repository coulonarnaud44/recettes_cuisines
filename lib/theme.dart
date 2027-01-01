import 'package:flutter/material.dart';

/// Couleurs d'une cuisine à l'ancienne : papier crème, rouge tomate, vert sauge
/// et jaune beurre. Toujours claires, même si l'appareil est en mode sombre.
class Teintes {
  const Teintes._();

  static const carnet = Teintes._();
  static Teintes de(BuildContext _) => carnet;

  Color get fond => const Color(0xFFFBF1DC);
  Color get papier => const Color(0xFFFFFDF7);
  Color get encre => const Color(0xFF3D2B1F);
  Color get discret => const Color(0xFF6E5847);

  /// Titres, boutons, favoris.
  Color get rouge => const Color(0xFFB8372B);

  /// Sous-titres, jours, numéros d'étape.
  Color get vert => const Color(0xFF4C6B3A);

  /// Minuteurs et choix en cours.
  Color get beurre => const Color(0xFFF8DA8C);
  Color get trait => const Color(0xFFEFE0C2);
  Color get bord => const Color(0xFFCFB88F);
  Color get ruban => const Color(0xCCF3D793);
  Color get or => const Color(0xFFC98A16);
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

ThemeData themeCarnet() {
  const t = Teintes.carnet;
  final forme = RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
  final texteBouton = corps(15, t.encre, graisse: 600).copyWith(height: 1.2);
  OutlineInputBorder bord(Color c, double l) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c, width: l));
  const marge = EdgeInsets.symmetric(horizontal: 16, vertical: 10);
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: t.rouge,
      primary: t.rouge,
      onPrimary: t.papier,
      secondary: t.vert,
      error: t.rouge,
      surface: t.fond,
      surfaceContainer: t.papier,
      surfaceContainerHigh: t.papier,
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
    canvasColor: t.papier,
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
      focusedBorder: bord(t.vert, 2),
      errorBorder: bord(t.rouge, 1.5),
      focusedErrorBorder: bord(t.rouge, 2),
      errorStyle: corps(13, t.rouge),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: t.papier,
      selectedColor: t.beurre,
      side: BorderSide(color: t.bord),
      shape: const StadiumBorder(),
      showCheckmark: false,
      labelStyle: corps(14, t.encre, graisse: 600),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: t.vert,
      contentTextStyle: corps(15, t.papier),
      actionTextColor: t.beurre,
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
      indicatorColor: t.beurre,
      iconTheme: WidgetStateProperty.resolveWith(
          (e) => IconThemeData(color: e.contains(WidgetState.selected) ? t.rouge : t.discret)),
      labelTextStyle: WidgetStateProperty.resolveWith((e) =>
          corps(12, e.contains(WidgetState.selected) ? t.rouge : t.discret, graisse: 600)),
    ),
  );
}
