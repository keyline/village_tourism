import 'dart:convert';

import 'package:flutter/material.dart';

@immutable
class RichDescriptionValue {
  const RichDescriptionValue({required this.html, required this.plainText});
  final String html;
  final String plainText;

  int get wordCount =>
      RegExp(r'[^\s\u0085]+', unicode: true).allMatches(plainText).length;

  static RichDescriptionValue? fromMessage(Map<String, dynamic> data) {
    if (data['html'] is! String || data['plainText'] is! String) return null;
    return RichDescriptionValue(
      html: data['html'] as String,
      plainText: data['plainText'] as String,
    );
  }
}

class RichDescriptionController extends TextEditingController {
  RichDescriptionController({String html = '', String plainText = ''})
    : _plainText = plainText,
      super(
        text: html.isNotEmpty
            ? html
            : plainText.isEmpty
            ? ''
            : '<p>${const HtmlEscape().convert(plainText).replaceAll('\n', '<br>')}</p>',
      );

  String _plainText;
  RichDescriptionValue get description =>
      RichDescriptionValue(html: text, plainText: _plainText);

  void updateDescription(RichDescriptionValue description) {
    _plainText = description.plainText;
    value = TextEditingValue(text: description.html);
  }
}
