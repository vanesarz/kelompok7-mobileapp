import 'package:flutter/material.dart';

const ink = Color(0xFF132744);
const muted = Color(0xFF556882);
const campusBlue = Color(0xFF1756D9);
const campusNavy = Color(0xFF102D68);
const canvas = Color(0xFFF4F7FC);
const outline = Color(0xFFDFE6F1);
const statusGreen = Color(0xFF087456);
const statusAmber = Color(0xFF925006);

const campusGradient = LinearGradient(
  colors: [campusNavy, campusBlue, Color(0xFF1894C2)],
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
);

final _inputBorder = OutlineInputBorder(
  borderRadius: BorderRadius.circular(14),
  borderSide: const BorderSide(color: Color(0xFFCCD7E8)),
);
final _buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(14),
);

final campusTheme = ThemeData(
  useMaterial3: true,
  fontFamily: 'Roboto',
  colorScheme: ColorScheme.fromSeed(seedColor: campusBlue).copyWith(
    primary: campusBlue,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: ink,
    onSurfaceVariant: muted,
    outline: const Color(0xFFBDD0E5),
    outlineVariant: outline,
    secondaryContainer: const Color(0xFFE5EEFF),
    onSecondaryContainer: campusBlue,
  ),
  scaffoldBackgroundColor: canvas,
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: ink,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
    elevation: 0,
    scrolledUnderElevation: 0.6,
    toolbarHeight: 66,
    titleTextStyle: TextStyle(
      fontFamily: 'Roboto',
      color: ink,
      fontSize: 20,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
    ),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    indicatorColor: const Color(0xFFE5EEFF),
    height: 72,
    labelTextStyle: WidgetStateProperty.resolveWith((states) {
      final selected = states.contains(WidgetState.selected);
      return TextStyle(
        fontSize: 12,
        color: selected ? campusBlue : muted,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
      );
    }),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
    border: _inputBorder,
    enabledBorder: _inputBorder,
    focusedBorder: _inputBorder.copyWith(
      borderSide: const BorderSide(color: campusBlue, width: 1.8),
    ),
    hintStyle: const TextStyle(fontSize: 14, color: muted),
    errorMaxLines: 3,
  ),
  cardTheme: CardThemeData(
    color: Colors.white,
    elevation: 0,
    margin: EdgeInsets.zero,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: outline),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      shape: _buttonShape,
      minimumSize: const Size(44, 48),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 15,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      shape: _buttonShape,
      minimumSize: const Size(44, 46),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    ),
  ),
  snackBarTheme: SnackBarThemeData(
    backgroundColor: ink,
    actionTextColor: const Color(0xFF95DDFF),
    behavior: SnackBarBehavior.floating,
    shape: _buttonShape,
  ),
);
