import 'package:flutter/material.dart';

import 'api.dart';

/// The web's colours (apps/web/tailwind.config.ts).
class C {
  static const brand50 = Color(0xFFECFBF7);
  static const brand500 = Color(0xFF0D7F72);
  static const brand600 = Color(0xFF0B6B61);
  static const ink50 = Color(0xFFF5F6FA);
  static const ink100 = Color(0xFFE9EBF3);
  static const ink200 = Color(0xFFCDD1E1);
  static const ink400 = Color(0xFF7A81A0);
  static const ink500 = Color(0xFF565D7D);
  static const ink800 = Color(0xFF1B1E30);
  static const ink900 = Color(0xFF11121D);
  static const green500 = Color(0xFF10B981);
  static const green600 = Color(0xFF059669);
  static const red50 = Color(0xFFFEF2F2);
  static const red700 = Color(0xFFB91C1C);
}

ThemeData buildTheme() {
  const font = 'BeVietnamPro';
  OutlineInputBorder border(Color c, [double w = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide(color: c, width: w));
  return ThemeData(
    useMaterial3: true,
    fontFamily: font,
    colorScheme: ColorScheme.fromSeed(seedColor: C.brand500, primary: C.brand500, surface: Colors.white),
    scaffoldBackgroundColor: C.ink50,
    textTheme: const TextTheme(bodyMedium: TextStyle(fontSize: 14.5, color: C.ink800, height: 1.45)),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: C.ink900,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(fontFamily: font, fontSize: 17, fontWeight: FontWeight.w800, color: C.ink900),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.ink50,
      border: border(C.ink200),
      enabledBorder: border(C.ink200),
      focusedBorder: border(C.brand500, 1.8),
    ),
    navigationBarTheme: const NavigationBarThemeData(backgroundColor: Colors.white, indicatorColor: C.brand50, surfaceTintColor: Colors.transparent),
  );
}

class Btn extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool busy, outlined;
  final IconData? icon;
  final Color color;
  const Btn(this.label, {super.key, required this.onTap, this.busy = false, this.outlined = false, this.icon, this.color = C.brand500});

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? C.ink800 : Colors.white;
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: busy ? null : onTap,
        style: FilledButton.styleFrom(
          backgroundColor: outlined ? Colors.white : color,
          foregroundColor: fg,
          padding: const EdgeInsets.symmetric(vertical: 15),
          side: outlined ? const BorderSide(color: C.ink200) : null,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontFamily: 'BeVietnamPro', fontSize: 16, fontWeight: FontWeight.w700),
        ),
        icon: busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : (icon == null ? const SizedBox.shrink() : Icon(icon)),
        label: Text(label),
      ),
    );
  }
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18)});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: C.ink100)),
        child: Padding(padding: padding, child: child),
      );
}

class PanelTitle extends StatelessWidget {
  final String text;
  const PanelTitle(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text.toUpperCase(), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: C.brand600, letterSpacing: 0.4)),
      );
}

class Muted extends StatelessWidget {
  final String text;
  final TextAlign? align;
  const Muted(this.text, {super.key, this.align});
  @override
  Widget build(BuildContext context) => Text(text, textAlign: align, style: const TextStyle(fontSize: 13.5, color: C.ink500, height: 1.45));
}

class ErrorNote extends StatelessWidget {
  final String text;
  const ErrorNote(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: C.red50, borderRadius: BorderRadius.circular(10)),
        child: Text(text, style: const TextStyle(color: C.red700, fontWeight: FontWeight.w600)),
      );
}

/// Resolves an event id to its name.
class EventTitle extends StatelessWidget {
  final String eventId;
  const EventTitle(this.eventId, {super.key});
  @override
  Widget build(BuildContext context) => FutureBuilder<String>(
        future: api.eventTitle(eventId),
        builder: (_, s) => Text(s.data ?? 'Sự kiện', style: const TextStyle(fontWeight: FontWeight.w600, color: C.ink800)),
      );
}
