import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract class AppTypography {
  static TextStyle get headingLarge1 => GoogleFonts.fredoka(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    height: 1.2,
  );

  static TextStyle get headingLarge2 => GoogleFonts.plusJakartaSans(
    fontSize: 28,
    fontWeight: FontWeight.bold,
    height: 1.2,
  );

  static TextStyle get headingMedium1 => GoogleFonts.fredoka(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static TextStyle get headingMedium2 => GoogleFonts.plusJakartaSans(
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static TextStyle get titleLarge1 => GoogleFonts.fredoka(
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );

  static TextStyle get titleLarge2 => GoogleFonts.plusJakartaSans(
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );

  static TextStyle get bodyMedium1 => GoogleFonts.fredoka(
    fontSize: 14,
    fontWeight: FontWeight.normal,
  );

  static TextStyle get bodyMedium2 => GoogleFonts.plusJakartaSans(
    fontSize: 14,
    fontWeight: FontWeight.normal,
  );

  static TextStyle get caption1 => GoogleFonts.fredoka(
    fontSize: 12,
    fontWeight: FontWeight.w400,
  );

  static TextStyle get caption2 => GoogleFonts.plusJakartaSans(
    fontSize: 12,
    fontWeight: FontWeight.w400,
  );
}