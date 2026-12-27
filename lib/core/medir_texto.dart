import 'dart:math';

import 'package:flutter/material.dart';

/// Tamanho de [texto] numa só linha, com a letra e o espaço do texto do
/// aparelho.
Size medirTexto(BuildContext context, String texto, TextStyle estilo) {
  final medida = TextPainter(
    text: TextSpan(
      text: texto,
      style: estilo.copyWith(
        height: MediaQuery.maybeLineHeightScaleFactorOverrideOf(context),
        letterSpacing: MediaQuery.maybeLetterSpacingOverrideOf(context),
        wordSpacing: MediaQuery.maybeWordSpacingOverrideOf(context),
      ),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  )..layout();
  final tamanho = medida.size;
  medida.dispose();
  return tamanho;
}

/// Largura da palavra mais comprida de [texto]: com menos espaço do que isto,
/// o texto parte a meio de uma palavra.
double larguraMaiorPalavra(
  BuildContext context,
  String texto,
  TextStyle estilo,
) => texto
    .split(' ')
    .map((p) => medirTexto(context, p, estilo).width)
    .fold(0, max);
