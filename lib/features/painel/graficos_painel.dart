import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/formatos.dart';
import '../../core/medir_texto.dart';
import '../../core/tema.dart';
import '../../core/valor_destaque.dart';
import '../../domain/orcamento.dart';
import '../estatisticas/cores.dart';

const _tabular = [FontFeature.tabularFigures()];

/// Total do período no cabeçalho azul, com o anel do orçamento à direita
/// (decisão 0016). Sem [orcamento], sem anel nem a linha "faltam".
class HeroiPainel extends StatelessWidget {
  const HeroiPainel({
    super.key,
    required this.rotulo,
    required this.totalCent,
    this.orcamento,
    this.aoTocarAnel,
  });

  final String rotulo;
  final int totalCent;

  /// Total do mês contra o orçamento (só "Este mês" e todas as lojas).
  final LinhaOrcamento? orcamento;

  /// Abre a folha do orçamento; sem isto, o anel é só informação.
  final VoidCallback? aoTocarAnel;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = CoresCabaz.of(context);
    final branco = TextStyle(color: cores.sobreGradiente);
    final o = orcamento;
    final estilo = tema.textTheme.bodyMedium!.merge(branco);
    final estiloFalta = estilo.copyWith(fontFeatures: _tabular);
    final estiloTotal = tema.textTheme.headlineLarge!
        .merge(branco)
        .copyWith(fontWeight: FontWeight.bold, fontFeatures: _tabular);
    final falta = o == null
        ? ''
        : o.faltaCent >= 0
        ? 'faltam ${formatarCent(o.faltaCent)} de '
              '${formatarCent(o.orcamentoCent)}'
        : 'passou ${formatarCent(-o.faltaCent)}';
    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(rotulo, style: estilo),
        ValorDestaque(cent: totalCent, estilo: estiloTotal),
        if (o != null) Text(falta, style: estiloFalta),
      ],
    );
    if (o == null) return textos;

    final anel = _anel(cores, o);
    // Os cêntimos podem passar para baixo dos euros; os euros e as palavras
    // não podem partir.
    final euros = formatarCent(totalCent).split(',').first;
    final minimo = [
      medirTexto(context, euros, estiloTotal).width,
      larguraMaiorPalavra(context, rotulo, estilo),
      larguraMaiorPalavra(context, falta, estiloFalta),
    ].reduce(max);
    final larguraAnel =
        AnelOrcamento.diametro(context, o) + (aoTocarAnel == null ? 0 : _seta);
    return LayoutBuilder(
      builder: (context, c) => c.maxWidth >= minimo + 12 + larguraAnel
          ? Row(
              children: [
                Expanded(child: textos),
                const SizedBox(width: 12),
                anel,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [textos, const SizedBox(height: 12), anel],
            ),
    );
  }

  static const _seta = 24.0;

  Widget _anel(CoresCabaz cores, LinhaOrcamento linha) {
    final anel = AnelOrcamento(linha: linha);
    if (aoTocarAnel == null) return anel;
    final pct = percentagemGasta(linha);
    return Semantics(
      container: true,
      button: true,
      label:
          '${pct == null ? 'Orçamento' : 'Orçamento: $pct % gasto'}. '
          'Abrir orçamento',
      onTap: aoTocarAnel,
      excludeSemantics: true,
      // Sem um Material próprio, o toque não se via sobre o gradiente.
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: aoTocarAnel,
          customBorder: const StadiumBorder(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              anel,
              Icon(
                Icons.chevron_right,
                size: _seta,
                color: cores.sobreGradiente,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Anel com a percentagem gasta ao centro: 70 px, ou mais se a letra grande
/// precisar. O progresso fica vermelho-claro quando o orçamento é ultrapassado
/// (o texto diz "passou").
class AnelOrcamento extends StatelessWidget {
  const AnelOrcamento({super.key, required this.linha});

  final LinhaOrcamento linha;

  static const tamanho = 70.0;
  static const _traco = 4.0;

  static String _texto(LinhaOrcamento linha) =>
      switch (percentagemGasta(linha)) {
        null => '—',
        final pct => '$pct %',
      };

  static TextStyle _estilo(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge!.copyWith(
        color: CoresCabaz.of(context).sobreGradiente,
        fontWeight: FontWeight.bold,
        fontFeatures: _tabular,
      );

  /// Tamanho do anel de [linha] com a letra do aparelho.
  static double diametro(BuildContext context, LinhaOrcamento linha) {
    final texto = medirTexto(context, _texto(linha), _estilo(context));
    return diametroAnel(
      minimo: tamanho,
      largura: texto.width,
      altura: texto.height,
      traco: _traco,
      folga: 4,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cores = CoresCabaz.of(context);
    final pct = percentagemGasta(linha);
    final passou = linha.nivel == NivelOrcamento.passou;
    return Semantics(
      label: pct == null ? 'Orçamento' : 'Orçamento: $pct % gasto',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: diametro(context, linha),
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: linha.orcamentoCent <= 0
                    ? 1
                    : min(linha.gastoCent / linha.orcamentoCent, 1),
                strokeWidth: _traco,
                backgroundColor: cores.brancoSobreAzul25,
                color: passou ? cores.anelPassou : cores.anelOk,
              ),
            ),
            Text(_texto(linha), style: _estilo(context)),
          ],
        ),
      ),
    );
  }
}

/// Item de um gráfico do Painel; com [aoTocar] a linha é um botão (Fase 14).
typedef ItemPainel = ({
  String rotulo,
  int cent,
  Color cor,
  VoidCallback? aoTocar,
});

/// Parte de [cent] em [totalCent], arredondada à unidade: a soma das partes
/// pode dar 99 ou 101. Um valor pequeno nunca aparece como "0 %".
String percentagemDe(int cent, int totalCent) {
  final pct = totalCent <= 0 ? 0 : (cent * 100 / totalCent).round();
  return cent > 0 && pct == 0 ? '<1 %' : '$pct %';
}

/// Linha com o rótulo e o valor (e o [detalhe]) lidos juntos pelo leitor de
/// ecrã e 48 px de toque quando é um botão.
class _LinhaTocavel extends StatelessWidget {
  const _LinhaTocavel({required this.item, this.detalhe, required this.child});

  final ItemPainel item;
  final String? detalhe;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: ['${item.rotulo}: ${formatarCent(item.cent)}', ?detalhe].join(', '),
    button: item.aoTocar != null,
    onTap: item.aoTocar,
    excludeSemantics: true,
    child: InkWell(
      onTap: item.aoTocar,
      borderRadius: BorderRadius.circular(8),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: item.aoTocar == null ? 0 : 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: child,
        ),
      ),
    ),
  );
}

/// "Por loja": anel com uma fatia por loja, nº de lojas ao centro e a
/// legenda, com o valor e a percentagem, ao lado (por baixo, se não couber).
class DonutLojas extends StatelessWidget {
  const DonutLojas({super.key, required this.itens});

  final List<ItemPainel> itens;

  static const tamanho = 92.0;
  static const traco = 7.0;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) return const Text('Sem dados no período.');
    final tema = Theme.of(context);
    final n = itens.length;
    final anel = SizedBox.square(
      dimension: tamanho,
      child: CustomPaint(
        painter: PintorDonut(
          valores: [for (final i in itens) i.cent],
          cores: [for (final i in itens) i.cor],
          pista: CoresCabaz.of(context).pista,
        ),
        child: Center(
          child: Semantics(
            label: n == 1 ? '1 loja' : '$n lojas',
            excludeSemantics: true,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$n',
                  style: tema.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                // Com letra muito grande só o número cabe no anel (o leitor
                // de ecrã lê "N lojas" na mesma).
                if (MediaQuery.textScalerOf(context).scale(1) <= 1.3)
                  Text(
                    n == 1 ? 'loja' : 'lojas',
                    style: tema.textTheme.labelSmall?.copyWith(
                      color: tema.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    final total = itens.fold(0, (soma, i) => soma + i.cent);
    final estiloPct = tema.textTheme.bodyMedium!.copyWith(
      color: tema.colorScheme.onSurfaceVariant,
      fontFeatures: _tabular,
    );
    final estiloValor = tema.textTheme.bodyMedium!.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: _tabular,
    );
    // Todas com a largura da maior, para os valores ficarem alinhados.
    final larguraPct = larguraMaior(
      context,
      itens.map((i) => percentagemDe(i.cent, total)),
      estiloPct,
    );
    // Se um nome não couber ao lado dos valores, passam todos para baixo.
    final minimo =
        10 +
        8 +
        larguraMaior(
          context,
          itens.map((i) => i.rotulo),
          tema.textTheme.bodyMedium!,
        ) +
        8 +
        larguraMaior(
          context,
          itens.map((i) => formatarEuros(i.cent)),
          estiloValor,
        ) +
        8 +
        larguraPct;
    Widget legenda({required bool porBaixo}) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final i in itens)
          _LinhaTocavel(
            item: i,
            detalhe: percentagemDe(i.cent, total),
            child: Row(
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: i.cor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: NomeEValores(
                    porBaixo: porBaixo,
                    nome: Text(i.rotulo),
                    valores: Wrap(
                      spacing: 8,
                      children: [
                        Text(formatarEuros(i.cent), style: estiloValor),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: porBaixo ? 0 : larguraPct,
                          ),
                          child: Text(
                            percentagemDe(i.cent, total),
                            textAlign: TextAlign.end,
                            style: estiloPct,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, c) {
        final escala = MediaQuery.textScalerOf(context);
        final aoLado = c.maxWidth >= tamanho + 16 + escala.scale(200);
        return aoLado
            ? Row(
                children: [
                  anel,
                  const SizedBox(width: 16),
                  Expanded(
                    child: legenda(
                      porBaixo: c.maxWidth - tamanho - 16 < minimo,
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: anel),
                  const SizedBox(height: 12),
                  legenda(porBaixo: c.maxWidth < minimo),
                ],
              );
      },
    );
  }
}

/// Fatias do [DonutLojas], a começar em cima e no sentido dos ponteiros.
class PintorDonut extends CustomPainter {
  const PintorDonut({
    required this.valores,
    required this.cores,
    required this.pista,
  });

  final List<int> valores;
  final List<Color> cores;
  final Color pista;

  /// Ângulos (início, varrimento) de cada fatia, em radianos.
  List<(double, double)> fatias() {
    final total = valores.fold(0, (a, b) => a + b);
    if (total <= 0) return const [];
    final r = <(double, double)>[];
    var inicio = -pi / 2;
    for (final v in valores) {
      final varrimento = 2 * pi * v / total;
      r.add((inicio, varrimento));
      inicio += varrimento;
    }
    return r;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final raio = (min(size.width, size.height) - DonutLojas.traco) / 2;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: raio,
    );
    final tinta = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = DonutLojas.traco;
    canvas.drawCircle(rect.center, raio, tinta..color = pista);
    final f = fatias();
    for (var i = 0; i < f.length; i++) {
      canvas.drawArc(rect, f[i].$1, f[i].$2, false, tinta..color = cores[i]);
    }
  }

  @override
  bool shouldRepaint(PintorDonut old) =>
      old.valores != valores || old.cores != cores || old.pista != pista;
}

/// "Por categoria": quadrado da categoria, nome (até 2 linhas), valor e uma
/// barra fina na cor de realce, proporcional à maior.
class LinhasCategoria extends StatelessWidget {
  const LinhasCategoria({super.key, required this.itens});

  final List<({ItemPainel item, CoresCategoria cores})> itens;

  @override
  Widget build(BuildContext context) {
    if (itens.isEmpty) return const Text('Sem dados no período.');
    final tema = Theme.of(context);
    final pista = CoresCabaz.of(context).pista;
    final maximo = itens.map((i) => i.item.cent).reduce(max);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (:item, :cores) in itens)
          _LinhaTocavel(
            item: item,
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: cores.fundo,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(cores.emoji, style: tema.textTheme.bodyMedium),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              item.rotulo,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatarCent(item.cent),
                            style: tema.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              fontFeatures: _tabular,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: maximo <= 0 ? 0 : item.cent / maximo,
                          minHeight: 5,
                          color: cores.realce,
                          backgroundColor: pista,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
