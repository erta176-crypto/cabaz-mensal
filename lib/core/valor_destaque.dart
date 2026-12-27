import 'package:flutter/material.dart';

import 'formatos.dart';

/// Valor em destaque: os euros no tamanho de [estilo] e os cêntimos com o
/// símbolo a metade, alinhados em cima. Se não couberem ao lado, os cêntimos
/// passam para baixo. O leitor de ecrã lê o valor inteiro, uma só vez.
class ValorDestaque extends StatelessWidget {
  const ValorDestaque({super.key, required this.cent, required this.estilo});

  final int cent;
  final TextStyle? estilo;

  @override
  Widget build(BuildContext context) {
    final valor = formatarCent(cent);
    final virgula = valor.indexOf(',');
    final base = (estilo ?? DefaultTextStyle.of(context).style).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final tamanho = base.fontSize ?? 14;
    return Semantics(
      container: true,
      label: valor,
      excludeSemantics: true,
      child: Wrap(
        children: [
          Text(valor.substring(0, virgula), style: base),
          Padding(
            // O espaço por cima dos algarismos cresce com a letra: sem esta
            // margem, os cêntimos ficavam acima do topo dos euros.
            padding: EdgeInsets.only(
              top: MediaQuery.textScalerOf(context).scale(tamanho) * 0.12,
            ),
            child: Text(
              valor.substring(virgula),
              style: base.copyWith(fontSize: tamanho / 2),
            ),
          ),
        ],
      ),
    );
  }
}
