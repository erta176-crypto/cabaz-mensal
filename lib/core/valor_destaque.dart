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
    final escala = MediaQuery.textScalerOf(context);
    // O Flutter amplia o conteúdo de um WidgetSpan com a escala dos euros; os
    // cêntimos usam a do seu próprio tamanho.
    final ampliacao = escala.scale(tamanho) / tamanho;
    return Semantics(
      container: true,
      label: valor,
      excludeSemantics: true,
      child: Text.rich(
        TextSpan(
          text: valor.substring(0, virgula),
          children: [
            _Centimos(
              texto: valor.substring(virgula),
              // O espaço por cima dos algarismos cresce com a letra: sem esta
              // margem, os cêntimos ficavam acima do topo dos euros.
              child: Padding(
                padding: EdgeInsets.only(top: tamanho * 0.12),
                child: Text(
                  valor.substring(virgula),
                  textScaler: TextScaler.noScaling,
                  style: base.copyWith(
                    fontSize: escala.scale(tamanho / 2) / ampliacao,
                  ),
                ),
              ),
            ),
          ],
        ),
        style: base,
      ),
    );
  }
}

/// Os cêntimos dentro do texto dos euros. O texto simples do conjunto é o
/// valor inteiro ("123,45 €"), em vez de um símbolo no lugar dos cêntimos.
class _Centimos extends WidgetSpan {
  const _Centimos({required this.texto, required super.child})
    : super(alignment: PlaceholderAlignment.top);

  final String texto;

  @override
  void computeToPlainText(
    StringBuffer buffer, {
    bool includeSemanticsLabels = true,
    bool includePlaceholders = true,
  }) {
    // Sem as descrições, o Flutter conta com um só carácter por widget.
    if (includeSemanticsLabels) {
      buffer.write(texto);
    } else {
      super.computeToPlainText(
        buffer,
        includeSemanticsLabels: includeSemanticsLabels,
        includePlaceholders: includePlaceholders,
      );
    }
  }
}
