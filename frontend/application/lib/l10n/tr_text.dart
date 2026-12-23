import 'package:flutter/widgets.dart' as flutter;
import 'package:flutter/widgets.dart' hide Text;

import 'app_language.dart';

export 'app_language.dart' show tr, trArgs, trValidator;

/// Same as Flutter's `Text`, but shown in the language chosen in the app.
///
/// Use it in every screen:
/// ```dart
/// import 'package:flutter/material.dart' hide Text;
/// import '../../l10n/tr_text.dart';
/// ```
/// then write English as usual, `Text('Save')`, and add the Marathi and
/// Hindi words to one of the strings_*.dart lists.
class Text extends StatelessWidget {
  const Text(
    String this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
  }) : textSpan = null;

  const Text.rich(
    InlineSpan this.textSpan, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
  }) : data = null;

  final String? data;
  final InlineSpan? textSpan;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;

  static InlineSpan _translate(InlineSpan span) => span is! TextSpan
      ? span
      : TextSpan(
          text: tr(span.text),
          children: span.children?.map(_translate).toList(),
          style: span.style,
          recognizer: span.recognizer,
          mouseCursor: span.mouseCursor,
          onEnter: span.onEnter,
          onExit: span.onExit,
          semanticsLabel: tr(span.semanticsLabel),
          locale: span.locale,
          spellOut: span.spellOut,
        );

  @override
  Widget build(BuildContext context) {
    final span = textSpan;
    if (span == null) {
      return flutter.Text(
        tr(data!),
        style: style,
        strutStyle: strutStyle,
        textAlign: textAlign,
        softWrap: softWrap,
        overflow: overflow,
        textScaler: textScaler,
        maxLines: maxLines,
        semanticsLabel: tr(semanticsLabel),
        textWidthBasis: textWidthBasis,
        textHeightBehavior: textHeightBehavior,
      );
    }
    return flutter.Text.rich(
      _translate(span),
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: tr(semanticsLabel),
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
    );
  }
}
