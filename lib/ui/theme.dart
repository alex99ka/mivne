import 'package:flutter/material.dart';

import 'study/notebook.dart';

/// The only place colours are written: the notebook's black ink, petrol-blue pen,
/// highlighter, blue squares and red margin line; at night, a black-paper
/// notebook with light pens. Screens use [Pens.of] or the theme.
/// Drawings: magenta = input, orange = the parts, the pen = output, in every
/// lesson, and a wire that carries 1 is always in the pen's colour (checked with
/// the dataviz palette validator, all pairs, both themes).
@immutable
class Pens {
  const Pens({
    required this.paper,
    required this.grid,
    required this.ink,
    required this.muted,
    required this.accent,
    required this.marker,
    required this.input,
    required this.system,
    required this.right,
    required this.wrong,
    required this.rule,
    required this.sticky,
    required this.tape,
    required this.shade,
    required this.cover,
    required this.dividers,
  });

  final Color paper, grid, ink, muted, accent, marker, input, system, right, wrong;

  /// Margin line, sticky note, tape, shadow under scraps, the cover.
  final Color rule, sticky, tape, shade, cover;
  final List<Color> dividers;

  static const light = Pens(
    paper: Color(0xFFFFFFFF),
    grid: Color(0xFFDCE6F1),
    ink: Color(0xFF1C181B),
    muted: Color(0xFF6B646A),
    accent: Color(0xFF00729F),
    marker: Color(0xFFBFE3F2),
    input: Color(0xFFA0305F),
    system: Color(0xFFD9721A),
    right: Color(0xFF1E7B45),
    wrong: Color(0xFFB42318),
    rule: Color(0xFFE79AB0),
    sticky: Color(0xFFFFE78A),
    tape: Color(0xB3CFE3DA),
    shade: Color(0x331A232B),
    cover: Color(0xFF123F55),
    dividers: [Color(0xFFBFE3F2), Color(0xFFFBE08A), Color(0xFFC3E4D0), Color(0xFFF3CFDD)],
  );

  static const dark = Pens(
    paper: Color(0xFF1B191E),
    grid: Color(0xFF32313F),
    ink: Color(0xFFF2EEF1),
    muted: Color(0xFFA9A1A8),
    accent: Color(0xFF2E9ACB),
    marker: Color(0xFF1D4A60),
    input: Color(0xFFD2659B),
    system: Color(0xFFC98A14),
    right: Color(0xFF4CB57A),
    wrong: Color(0xFFF97066),
    rule: Color(0xFF7D3F59),
    sticky: Color(0xFF63541C),
    tape: Color(0x99566C64),
    shade: Color(0x80000000),
    cover: Color(0xFF0C2B3A),
    dividers: [Color(0xFF1D4A60), Color(0xFF5A4C1C), Color(0xFF24493A), Color(0xFF5E2C48)],
  );

  static Pens of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}

ThemeData appTheme(Brightness brightness) {
  final p = brightness == Brightness.dark ? Pens.dark : Pens.light;
  final scheme = ColorScheme.fromSeed(seedColor: p.accent, brightness: brightness).copyWith(
    primary: p.accent,
    onPrimary: p.paper,
    secondaryContainer: p.marker,
    onSecondaryContainer: p.ink,
    surface: p.paper,
    onSurface: p.ink,
    onSurfaceVariant: p.muted,
    outlineVariant: p.grid,
    error: p.wrong,
    surfaceTint: Colors.transparent,
  );
  return ThemeData(
    colorScheme: scheme,
    fontFamily: 'Rubik',
    scaffoldBackgroundColor: p.paper,
    dividerTheme: DividerThemeData(color: p.grid, space: 1, thickness: 1),
    appBarTheme: AppBarTheme(
      backgroundColor: p.paper,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(color: p.paper, elevation: 0),
    // Ink, not the pen: colour in this app belongs to the signals.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.ink,
        foregroundColor: p.paper,
        disabledBackgroundColor: p.grid,
        disabledForegroundColor: p.muted,
        minimumSize: const Size(64, 52),
        textStyle: const TextStyle(fontFamily: 'Rubik', fontSize: 17, fontWeight: FontWeight.w500),
        shape: const PenShape(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.ink,
        backgroundColor: p.paper,
        side: BorderSide(color: p.ink, width: 1.6),
        minimumSize: const Size(64, 48),
        textStyle: const TextStyle(fontFamily: 'Rubik', fontSize: 16, fontWeight: FontWeight.w500),
        shape: const PenShape(),
      ),
    ),
    // Written on a line, not in a box.
    inputDecorationTheme: InputDecorationTheme(
      hintStyle: TextStyle(color: p.muted),
      border: UnderlineInputBorder(borderSide: BorderSide(color: p.ink)),
      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: p.ink, width: 1.4)),
      focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: p.accent, width: 2.4)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.paper,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: p.rule,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(6)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.paper,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        fontFamily: 'Rubik',
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: p.ink,
      ),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(6))),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
  );
}

Color skeletonColor(BuildContext context) => Pens.of(context).grid;
