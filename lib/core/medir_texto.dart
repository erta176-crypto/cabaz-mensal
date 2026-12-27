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

/// Largura do mais comprido de [textos], cada um numa só linha.
double larguraMaior(
  BuildContext context,
  Iterable<String> textos,
  TextStyle estilo,
) => textos.map((t) => medirTexto(context, t, estilo).width).fold(0, max);

/// Diâmetro de um anel com um texto de [largura] × [altura] lá dentro: a
/// diagonal do texto, o [traco] e a [folga] dos dois lados, nunca menos do que
/// [minimo]. Medido, porque a escala da letra do Android não é linear.
double diametroAnel({
  required double minimo,
  required double largura,
  required double altura,
  required double traco,
  required double folga,
}) => max(
  minimo,
  sqrt(largura * largura + altura * altura) + 2 * (traco + folga),
);

/// Nome à esquerda e valores à direita ou, com [porBaixo], os valores por
/// baixo do nome: com letra grande, o nome não parte a meio de uma palavra.
class NomeEValores extends StatelessWidget {
  const NomeEValores({
    super.key,
    required this.porBaixo,
    required this.nome,
    required this.valores,
  });

  final bool porBaixo;
  final Widget nome;
  final Widget valores;

  @override
  Widget build(BuildContext context) => porBaixo
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [nome, valores],
        )
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: nome),
            const SizedBox(width: 8),
            valores,
          ],
        );
}
