import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Palavras de [texto] que estão partidas por mais de uma linha.
List<String> palavrasPartidas(WidgetTester t, Finder texto) {
  final p = t.renderObject<RenderParagraph>(
    find
        .descendant(
          of: texto,
          matching: find.byWidgetPredicate((w) => w is RichText),
          matchRoot: true,
        )
        .first,
  );
  // As posições do texto desenhado: um widget dentro do texto (os cêntimos do
  // ValorDestaque) conta um carácter, \uFFFC, e não faz parte da palavra.
  final conteudo = p.text.toPlainText(includeSemanticsLabels: false);
  return [
    for (final m in RegExp(r'[^\s\uFFFC]+').allMatches(conteudo))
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
