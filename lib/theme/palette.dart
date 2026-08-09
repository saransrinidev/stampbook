import 'package:flutter/material.dart';

/// App color palette derived from the reference swatch
/// #111214 | #2A2D2F | #FF7A1A | #FFD0A6 | #CFD4D7
class Palette {
  Palette._();

  // ─── Dark Mode ──────────────────────────────────────────────────────────────
  static const Color bg = Color(0xFF111214);            // deep black
  static const Color surface = Color(0xFF1A1C1E);       // card bg
  static const Color surfaceLight = Color(0xFF2A2D2F);  // elevated / nav bar
  static const Color subtle = Color(0xFF3A3D40);        // borders, dividers

  // ─── Light Mode ─────────────────────────────────────────────────────────────
  static const Color lightBg = Color(0xFFF8F8F9);       // off-white bg
  static const Color lightSurface = Color(0xFFFFFFFF);  // card bg
  static const Color lightSurfaceAlt = Color(0xFFEEF0F2); // elevated
  static const Color lightBorder = Color(0xFFCFD4D7);   // borders

  // ─── Accent Colors ──────────────────────────────────────────────────────────
  static const Color orange = Color(0xFFFF7A1A);        // primary accent
  static const Color peach = Color(0xFFFFD0A6);         // secondary / highlight
  static const Color silver = Color(0xFFCFD4D7);        // muted accent

  // ─── Text Colors ────────────────────────────────────────────────────────────
  static const Color white = Color(0xFFFAFAFA);
  static const Color darkText = Color(0xFF111214);
  static const Color muted = Color(0xFF7A7D80);         // secondary text (dark)
  static const Color lightMuted = Color(0xFF6B6E72);    // secondary text (light)
}
