import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Palavras de [texto] que estão partidas por mais de uma linha.
List<String> palavrasPartidas(WidgetTester t, Finder texto) {
  final p = t.renderObject<RenderParagraph>(
    find.descendant(
      of: texto,
      matching: find.byWidgetPredicate((w) => w is RichText),
      matchRoot: true,
    ),
  );
  final conteudo = p.text.toPlainText();
  return [
    for (final m in RegExp(r'\S+').allMatches(conteudo))
      if ({
            for (final c in p.getBoxesForSelection(
              TextSelection(baseOffset: m.start, extentOffset: m.end),
            ))
              c.top.round(),
          }.length >
          1)
        m[0]!,
  ];
}
