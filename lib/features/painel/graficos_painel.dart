import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/formatos.dart';
import '../../core/tema.dart';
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
  });

  final String rotulo;
  final int totalCent;

  /// Total do mês contra o orçamento (só "Este mês" e todas as lojas).
  final LinhaOrcamento? orcamento;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = CoresCabaz.of(context);
    final branco = TextStyle(color: cores.sobreGradiente);
    final o = orcamento;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(rotulo, style: tema.textTheme.bodyMedium?.merge(branco)),
              Text(
                formatarCent(totalCent),
                style: tema.textTheme.headlineLarge
                    ?.merge(branco)
                    .copyWith(
                      fontWeight: FontWeight.bold,
                      fontFeatures: _tabular,
                    ),
              ),
              if (o != null)
                Text(
                  o.faltaCent >= 0
                      ? 'faltam ${formatarCent(o.faltaCent)} de '
                            '${formatarCent(o.orcamentoCent)}'
                      : 'passou ${formatarCent(-o.faltaCent)}',
                  style: tema.textTheme.bodyMedium
                      ?.merge(branco)
                      .copyWith(fontFeatures: _tabular),
                ),
            ],
          ),
        ),
        if (o != null) ...[const SizedBox(width: 12), AnelOrcamento(linha: o)],
      ],
    );
  }
}

/// Anel de 70 px com a percentagem gasta ao centro; o progresso fica
/// vermelho-claro quando o orçamento é ultrapassado (o texto diz "passou").
class AnelOrcamento extends StatelessWidget {
  const AnelOrcamento({super.key, required this.linha});

  final LinhaOrcamento linha;

  static const tamanho = 70.0;

  @override
  Widget build(BuildContext context) {
    final cores = CoresCabaz.of(context);
    final pct = percentagemGasta(linha);
    final passou = linha.nivel == NivelOrcamento.passou;
    return Semantics(
      label: pct == null ? 'Orçamento' : 'Orçamento: $pct % gasto',
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: tamanho,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: linha.orcamentoCent <= 0
                    ? 1
                    : min(linha.gastoCent / linha.orcamentoCent, 1),
                strokeWidth: 4,
                backgroundColor: cores.brancoSobreAzul25,
                color: passou ? cores.anelPassou : cores.anelOk,
              ),
            ),
            Text(
              pct == null ? '—' : '$pct %',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: cores.sobreGradiente,
                fontWeight: FontWeight.bold,
                fontFeatures: _tabular,
              ),
            ),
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

/// Linha com o rótulo e o valor lidos juntos pelo leitor de ecrã e 48 px de
/// toque quando é um botão.
class _LinhaTocavel extends StatelessWidget {
  const _LinhaTocavel({required this.item, required this.child});

  final ItemPainel item;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${item.rotulo}: ${formatarCent(item.cent)}',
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
/// legenda ao lado (por baixo, se não couber).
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
    final legenda = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final i in itens)
          _LinhaTocavel(
            item: i,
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
                Expanded(child: Text(i.rotulo)),
                const SizedBox(width: 8),
                Text(
                  formatarEuros(i.cent),
                  style: tema.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: _tabular,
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
        final aoLado = c.maxWidth >= tamanho + 16 + escala.scale(160);
        return aoLado
            ? Row(
                children: [
                  anel,
                  const SizedBox(width: 16),
                  Expanded(child: legenda),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: anel),
                  const SizedBox(height: 12),
                  legenda,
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
