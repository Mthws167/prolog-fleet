import 'package:flutter/material.dart';

import '../core/labels.dart';

/// Tokens extraídos do manual de marca Prolog (os mesmos de web/src/styles/tokens.css).
abstract final class AppColors {
  static const blue900 = Color(0xFF00133D);
  static const blue800 = Color(0xFF001C66);
  static const blue700 = Color(0xFF042688);
  static const blue600 = Color(0xFF042FAF);
  static const blue500 = Color(0xFF0439D3);
  static const blue300 = Color(0xFF7595E2);
  static const blue200 = Color(0xFFBCCFF9);
  static const blue100 = Color(0xFFE5ECFE);
  static const blue50 = Color(0xFFF6F8FF);
  static const cyan700 = Color(0xFF00717B);
  static const cyan500 = Color(0xFF00EFFF);
  static const cyan50 = Color(0xFFE9FFFD);
  static const orange800 = Color(0xFF752E02);
  static const orange700 = Color(0xFF9A400B);
  static const orange100 = Color(0xFFFEEEE1);
  static const gray900 = Color(0xFF17181D);
  static const gray700 = Color(0xFF3C4252);
  static const gray600 = Color(0xFF495063);
  static const gray500 = Color(0xFF6B7085);
  static const gray400 = Color(0xFF9EA0AF);
  static const gray300 = Color(0xFFD4D5DA);
  static const gray200 = Color(0xFFE6E7EB);
  static const gray100 = Color(0xFFF1F2F4);
  static const gray50 = Color(0xFFF8F9FB);
  static const red600 = Color(0xFFC62828);
  static const red50 = Color(0xFFFDECEC);
  static const green700 = Color(0xFF0F6B46);
  static const green50 = Color(0xFFE6F6EE);
  static const white = Color(0xFFFFFFFF);

  static const bg = gray50;
  static const surface = white;
  static const surfaceMuted = gray100;
  static const border = gray200;
  static const borderStrong = gray300;
  static const text = gray900;
  static const textMuted = gray600;
  static const textSubtle = gray500;
  static const primary = blue500;
  static const primarySoft = blue100;
  static const nav = blue700;
  static const navStrong = blue800;
  static const danger = red600;
  static const dangerSoft = red50;
  static const success = green700;
  static const successSoft = green50;
  static const warning = orange700;
  static const warningSoft = orange100;
  static const info = cyan700;
  static const infoSoft = cyan50;

  static ({Color fg, Color bg}) tone(Tone tone) => switch (tone) {
        Tone.primary => (fg: blue600, bg: primarySoft),
        Tone.success => (fg: success, bg: successSoft),
        Tone.warning => (fg: warning, bg: warningSoft),
        Tone.danger => (fg: danger, bg: dangerSoft),
        Tone.info => (fg: info, bg: infoSoft),
        Tone.neutral => (fg: gray600, bg: gray100),
      };
}

abstract final class AppSpace {
  static const s1 = 4.0;
  static const s2 = 8.0;
  static const s3 = 12.0;
  static const s4 = 16.0;
  static const s5 = 20.0;
  static const s6 = 24.0;
  static const s8 = 32.0;
}

abstract final class AppRadius {
  static const sm = 6.0;
  static const md = 10.0;
  static const lg = 14.0;
  static const xl = 20.0;
}

/// Pontos de quebra iguais aos do client React.
abstract final class Breakpoints {
  static const table = 768.0;
  static const sidebar = 1024.0;
  static const sheet = 640.0;
}

const headingFont = 'Prompt';
const bodyFont = 'Figtree';
