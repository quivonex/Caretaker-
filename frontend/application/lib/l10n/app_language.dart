import 'package:flutter/foundation.dart';

import '../storage/local_storage.dart';
import 'strings_care.dart';
import 'strings_common.dart';
import 'strings_money.dart';
import 'strings_people.dart';
import 'strings_server.dart';

/// Languages the app can be shown in.
enum AppLanguage {
  english('en', 'English'),
  marathi('mr', 'मराठी'),
  hindi('hi', 'हिन्दी');

  const AppLanguage(this.code, this.label);

  final String code;

  /// The name in its own script, so everyone can find their language.
  final String label;
}

/// The chosen language. It is kept on the phone, also after log out.
class LanguageController extends ValueNotifier<AppLanguage> {
  LanguageController([LocalStorage? storage])
      : _storage = storage ?? LocalStorage(),
        super(AppLanguage.english);

  static const String _key = 'caretaker.language';

  final LocalStorage _storage;

  Future<void> restore() async {
    final code = await _storage.read(_key);
    for (final language in AppLanguage.values) {
      if (language.code == code) value = language;
    }
  }

  Future<void> select(AppLanguage language) async {
    value = language;
    await _storage.write(_key, language.code);
  }
}

final LanguageController appLanguage = LanguageController();

/// [text] in the chosen language. Text without a translation (names, notes,
/// amounts) comes back unchanged.
///
/// `Text` widgets do this by themselves (see tr_text.dart). Use [tr] for the
/// strings that Flutter shows for us, such as a hint or a tooltip.
T tr<T extends String?>(T text) => text == null
    ? text
    : _translators[appLanguage.value]?.translate(text) as T? ?? text;

/// Fills `{0}`, `{1}` in a translated text: `trArgs('for {0}', [name])`.
String trArgs(String text, List<Object?> args) => tr(text).replaceAllMapped(
    RegExp(r'\{(\d+)\}'), (m) => '${args[int.parse(m[1]!)]}');

/// A form validator whose error is shown in the chosen language.
String? Function(T?)? trValidator<T>(String? Function(T?)? validator) =>
    validator == null ? null : (value) => tr(validator(value));

final Map<AppLanguage, Translator> _translators = {
  AppLanguage.marathi: Translator((t) => t.$1, optional: 'ऐच्छिक'),
  AppLanguage.hindi: Translator((t) => t.$2, optional: 'वैकल्पिक'),
};

/// Looks up English text in the strings_*.dart lists. Upper and lower case
/// do not matter.
///
/// A list entry can have placeholders for the parts that change:
/// - `{n}` a number or an amount, `{d}` a date or a time;
/// - `{l}` a word that is itself in the lists, e.g. a status;
/// - `{x}` any text, e.g. a name; `{s}` the plural "s".
/// A second one of the same kind is `{n2}`, `{d2}` and so on.
/// Entries with `{0}` are only used by [trArgs].
class Translator {
  Translator(String Function((String, String)) pick, {required this.optional}) {
    for (final list in const [
      commonStrings,
      careStrings,
      moneyStrings,
      peopleStrings,
      serverStrings,
    ]) {
      list.forEach((english, translations) {
        final target = pick(translations);
        if (_placeholder.hasMatch(english)) {
          _patterns.add(_Pattern(english, target));
        } else {
          _exact[english.toLowerCase()] = target;
        }
      });
    }
    // The most specific pattern first.
    _patterns.sort((a, b) => b.fixedLength.compareTo(a.fixedLength));
  }

  static final RegExp _placeholder = RegExp(r'\{[ndlxs]\d?\}');
  static final RegExp _letters = RegExp('[A-Za-z]');
  static final RegExp _date = RegExp(
      r'(\d{1,2} )(Jan|Feb|Mar|Apr|May|Jun|Jul|Aug|Sep|Oct|Nov|Dec)( \d{4})');
  static final RegExp _monthYear = RegExp(r'^([A-Z][a-z]+)( \d{4})$');
  static const List<String> _separators = [
    '\n', ' • ', ' · ', ' | ', ' - ', ', ', ': ',
  ];
  static const int _cacheSize = 3000;

  /// The word for "optional" at the end of a field label.
  final String optional;

  final Map<String, String> _exact = <String, String>{};
  final List<_Pattern> _patterns = <_Pattern>[];
  final Map<String, String> _cache = <String, String>{};

  String translate(String text) {
    if (!_letters.hasMatch(text)) return text;
    final known = _cache[text];
    if (known != null) return known;
    if (_cache.length >= _cacheSize) _cache.clear();
    return _cache[text] = _translate(text);
  }

  String _translate(String text) {
    final core = text.trim();
    final start = text.indexOf(core);
    final result = _whole(core) ?? _parts(core) ?? core;
    return text.substring(0, start) +
        result +
        text.substring(start + core.length);
  }

  /// The translation of all of [text], or null.
  String? _whole(String text) =>
      _label(text) ?? _fromPattern(text) ?? _dateText(text);

  /// A fixed text, also with "...", "*", ":" or "(optional)" behind it.
  String? _label(String text) {
    final exact = _exact[text.toLowerCase()];
    if (exact != null) return exact;
    for (final (end, translated) in [
      ('...', '...'),
      ('…', '…'),
      ('*', '*'),
      (':', ':'),
      ('(optional)', '($optional)'),
    ]) {
      if (text.length > end.length && text.endsWith(end)) {
        final rest = text.substring(0, text.length - end.length);
        final found = _label(rest.trimRight());
        if (found == null) return null;
        return '$found${rest.endsWith(' ') ? ' ' : ''}$translated';
      }
    }
    return null;
  }

  String? _fromPattern(String text) {
    final lower = text.toLowerCase();
    for (final pattern in _patterns) {
      if (!lower.contains(pattern.longestPart)) continue;
      final match = pattern.english.firstMatch(text);
      if (match == null) continue;
      final values = <String, String>{};
      for (final name in pattern.names) {
        final value = match.namedGroup(name)!;
        final label = _label(value) ?? _dateText(value);
        if (label == null && name.startsWith('l')) break;
        values[name] = label ?? value;
      }
      if (values.length < pattern.names.length) continue;
      return pattern.target.replaceAllMapped(
          _placeholder, (m) => values[m[0]!.replaceAll(RegExp('[{}]'), '')]!);
    }
    return null;
  }

  /// `05 Jan 2027`, `05 Jan 2027, 09:30` or `January 2027`.
  String? _dateText(String text) {
    final monthYear = _monthYear.firstMatch(text);
    final month = _exact[monthYear?[1]?.toLowerCase()];
    if (month != null) return '$month${monthYear![2]}';
    if (!_date.hasMatch(text)) return null;
    final result = text.replaceAllMapped(
        _date, (m) => '${m[1]}${_exact[m[2]!.toLowerCase()]}${m[3]}');
    return result;
  }

  /// `Weekly - 3 days` is translated piece by piece.
  String? _parts(String text) {
    for (final separator in _separators) {
      if (!text.contains(separator)) continue;
      final parts = text.split(separator);
      final translated = [
        for (final part in parts) _whole(part.trim()) ?? _parts(part) ?? part,
      ];
      if (listEquals(parts, translated)) continue;
      return translated.join(separator);
    }
    return null;
  }
}

/// A list entry with placeholders.
class _Pattern {
  _Pattern(String text, this.target) {
    final regex = StringBuffer('^');
    var end = 0;
    for (final match in Translator._placeholder.allMatches(text)) {
      _fixed(text.substring(end, match.start), regex);
      final name = text.substring(match.start + 1, match.end - 1);
      if (name == 's') {
        regex.write('s?');
      } else {
        names.add(name);
        regex.write('(?<$name>${_values[name[0]]})');
      }
      end = match.end;
    }
    _fixed(text.substring(end), regex);
    regex.write(r'$');
    english = RegExp(regex.toString(), caseSensitive: false, dotAll: true);
  }

  static const Map<String, String> _values = {
    'n': r'[₹+\-]?\s?\d[\d.,]*|-',
    'd': r'\d{1,2} [A-Z][a-z]{2} \d{4}(?:, \d{2}:\d{2})?|\d{1,2}:\d{2}|[-—]',
    'l': '.+?',
    'x': '.+?',
  };

  final String target;
  final List<String> names = <String>[];
  late final RegExp english;

  /// Length of the text around the placeholders.
  int fixedLength = 0;
  String longestPart = '';

  void _fixed(String part, StringBuffer regex) {
    regex.write(RegExp.escape(part));
    fixedLength += part.length;
    if (part.length > longestPart.length) longestPart = part.toLowerCase();
  }
}
