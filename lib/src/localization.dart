import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageController extends ValueNotifier<String> {
  LanguageController._(super.value);
  static const _key = 'selected_language';

  static Future<LanguageController> load() async {
    final prefs = await SharedPreferences.getInstance();
    return LanguageController._(prefs.getString(_key) ?? 'es');
  }

  Future<void> setLanguage(String language) async {
    if (language == value) return;
    value = language;
    await (await SharedPreferences.getInstance()).setString(_key, language);
  }
}

class L {
  final String language;
  const L(this.language);
  String t(String en, String es) => language == 'en' ? en : es;
}

class LanguageToggle extends StatelessWidget {
  final LanguageController controller;
  const LanguageToggle({super.key, required this.controller});

  @override
  Widget build(BuildContext context) => SegmentedButton<String>(
    segments: const [
      ButtonSegment(value: 'es', label: Text('ES')),
      ButtonSegment(value: 'en', label: Text('EN')),
    ],
    selected: {controller.value},
    showSelectedIcon: false,
    style: const ButtonStyle(
      visualDensity: VisualDensity.compact,
      textStyle: WidgetStatePropertyAll(
        TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
      ),
    ),
    onSelectionChanged: (value) => controller.setLanguage(value.first),
  );
}
