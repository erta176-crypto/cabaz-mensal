import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/formatos.dart';
import '../../core/medir_texto.dart';
import '../../core/tema.dart';
import '../../core/valor_destaque.dart';
import '../../data/providers.dart';
import '../../domain/estatisticas.dart';
import '../../domain/modelos.dart';
import '../../domain/orcamento.dart';
import '../estatisticas/cores.dart';
import '../shell/shell.dart';
import 'orcamento_cartao.dart';
import 'previsao_fecho.dart';

final _nomeMes = DateFormat('MMMM', 'pt_PT');

const _tabular = [FontFeature.tabularFigures()];

/// Folha com o que sobra do orçamento do mês de [hoje] (Fase 33, D15 a D17).
/// No ecrã largo é um diálogo de 480 px no máximo.
Future<void> abrirFolhaOrcamento(BuildContext context, DateTime hoje) {
  // Lido antes de abrir: a folha fica fora do ShellScope.
  final importar = ShellScope.of(context)?.importarTalao;
  final folha = FolhaOrcamento(hoje: hoje, aoImportar: importar);
  if (MediaQuery.sizeOf(context).width >= larguraEcraLargo) {
    return showDialog<void>(
      context: context,
      builder: (_) => Dialog(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(padding: const EdgeInsets.only(top: 24), child: folha),
        ),
      ),
    );
  }
  return showModalBottomSheet<void>(
    context: context,
    // Por cima da barra e do "+".
    useRootNavigator: true,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (_) => folha,
  );
}

/// Conteúdo da folha. Lê os providers, para se atualizar depois de editar.
class FolhaOrcamento extends ConsumerWidget {
  const FolhaOrcamento({super.key, required this.hoje, this.aoImportar});

  final DateTime hoje;

  /// Abre os atalhos de talões, depois de fechar a folha.
  final VoidCallback? aoImportar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mes = DateTime(hoje.year, hoje.month);
    final nomeMes = _nomeMes.format(mes);
    final gasto = ref
        .watch(painelProvider((periodo: Periodo.esteMes, lojaId: null)))
        .value
        ?.dados;
    final doMes = [
      for (final o
          in ref.watch(orcamentosProvider).value ?? const <Orcamento>[])
        if (o.mes == mes) o,
    ];
    final categorias =
        ref.watch(categoriasProvider).value ?? const <Categoria>[];
    final nomes = {for (final c in categorias) c.id: c.nome};

    final List<Widget> partes;
    if (gasto == null) {
      partes = const [Center(child: CircularProgressIndicator())];
    } else if (doMes.isEmpty) {
      partes = [
        _Titulo(titulo: 'Orçamento de $nomeMes'),
        const SizedBox(height: 12),
        OrcamentoVazio(mes: mes),
      ];
    } else {
      final r = compararOrcamento(doMes, gasto);
      partes = [
        _Titulo(contexto: 'Orçamento de $nomeMes', titulo: 'Total do mês'),
        const SizedBox(height: 16),
        if (r.total case final total?)
          _AnelGrande(linha: total)
        else
          Text('Sem total definido para $nomeMes.'),
        _Previsao(hoje: hoje, totalCent: r.total?.orcamentoCent),
        const SizedBox(height: 24),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (aoImportar case final importar?) ...[
              Expanded(
                child: _BotaoRedondo(
                  icone: Icons.receipt_long,
                  rotulo: 'Importar talão',
                  aoTocar: () {
                    Navigator.pop(context);
                    importar();
                  },
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: _BotaoRedondo(
                icone: Icons.edit_outlined,
                rotulo: 'Editar orçamento',
                aoTocar: () => editarOrcamento(
                  context,
                  mes: mes,
                  doMes: doMes,
                  categorias: categorias,
                ),
              ),
            ),
          ],
        ),
        if (r.categorias.isNotEmpty) ...[
          const SizedBox(height: 24),
          const _Titulo(contexto: 'Por categoria', titulo: 'Limites'),
          const SizedBox(height: 4),
          for (final c in r.categorias)
            _LinhaLimite(nome: nomes[c.categoriaId], linha: c),
        ],
      ];
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: partes,
      ),
    );
  }
}

/// Título em dois níveis, como nas secções do Painel. O contexto fica no
/// cinzento dos textos secundários: o coral não entra na folha (decisão 0030).
class _Titulo extends StatelessWidget {
  const _Titulo({this.contexto, required this.titulo});

  final String? contexto;
  final String titulo;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (contexto case final texto?)
          Text(
            texto,
            style: tema.textTheme.bodySmall?.copyWith(
              color: tema.colorScheme.onSurfaceVariant,
            ),
          ),
        Semantics(
          header: true,
          child: Text(
            titulo,
            style: tema.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

double _parteGasta(LinhaOrcamento l) =>
    l.orcamentoCent <= 0 ? 1 : min(l.gastoCent / l.orcamentoCent, 1);

/// Anel do total do mês com o que sobra (ou passou) ao centro. Cresce com a
/// letra até à largura disponível.
class _AnelGrande extends StatelessWidget {
  const _AnelGrande({required this.linha});

  final LinhaOrcamento linha;

  static const _minimo = 190.0;
  static const _traco = 8.0;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = CoresCabaz.of(context);
    final passou = linha.nivel == NivelOrcamento.passou;
    final valor = linha.faltaCent.abs();
    final pct = percentagemGasta(linha);
    final estiloValor = tema.textTheme.headlineMedium!.copyWith(
      color: passou ? tema.colorScheme.error : null,
      fontWeight: FontWeight.bold,
      fontFeatures: _tabular,
    );
    final estiloPassou = tema.textTheme.bodyMedium!.copyWith(
      color: tema.colorScheme.error,
    );
    final porBaixo = passou
        ? 'gastos ${formatarCent(linha.gastoCent)} de '
              '${formatarCent(linha.orcamentoCent)}'
        : 'disponíveis de ${formatarCent(linha.orcamentoCent)}'
              '${linha.nivel == NivelOrcamento.quase ? ' · quase no limite' : ''}';

    // O texto tem de caber no quadrado dentro do anel: a diagonal medida mais
    // o traço e uma folga. Medido, porque a escala do Android não é linear.
    final texto = formatarCent(valor);
    final virgula = texto.indexOf(',');
    final euros = medirTexto(context, texto.substring(0, virgula), estiloValor);
    final centimos = medirTexto(
      context,
      texto.substring(virgula),
      estiloValor.copyWith(fontSize: estiloValor.fontSize! / 2),
    );
    final cimo = medirTexto(context, 'passou', estiloPassou);
    final largura = max(
      euros.width + centimos.width,
      passou ? cimo.width : 0.0,
    );
    final altura = euros.height + (passou ? cimo.height : 0);
    final diametro = max(
      _minimo,
      sqrt(largura * largura + altura * altura) + 2 * (_traco + 8),
    );

    return Semantics(
      container: true,
      excludeSemantics: true,
      label: [
        passou
            ? 'Passou ${formatarCent(valor)}'
            : 'Sobram ${formatarCent(valor)}',
        porBaixo,
        if (pct != null) '$pct % gasto',
      ].join(', '),
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, c) => SizedBox.square(
              dimension: min(c.maxWidth, diametro),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.expand(
                    child: CircularProgressIndicator(
                      value: _parteGasta(linha),
                      strokeWidth: _traco,
                      strokeAlign: BorderSide.strokeAlignInside,
                      color: corDoNivel(linha.nivel, tema.colorScheme, cores),
                      backgroundColor: cores.pista,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(_traco + 8),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (passou) Text('passou', style: estiloPassou),
                        ValorDestaque(cent: valor, estilo: estiloValor),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            porBaixo,
            textAlign: TextAlign.center,
            style: tema.textTheme.bodyMedium?.copyWith(fontFeatures: _tabular),
          ),
        ],
      ),
    );
  }
}

/// "Previsão ≈ X €" e o estado face ao total. Sem previsão não ocupa espaço;
/// sem total do mês, só o valor.
class _Previsao extends ConsumerWidget {
  const _Previsao({required this.hoje, required this.totalCent});

  final DateTime hoje;
  final int? totalCent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = lerPrevisao(ref, hoje);
    if (p == null) return const SizedBox.shrink();
    final total = totalCent;
    final aspeto = total == null ? null : aspetoPrevisao(context, p, total);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          'Previsão para o fim do mês, cerca de ${emEuros(p.previsaoCent)}.'
          '${aspeto?.frase ?? ''}',
      child: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Previsão ≈\u00A0${formatarCent(p.previsaoCent)}',
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(fontFeatures: _tabular),
            ),
            if (aspeto != null) ...[
              const SizedBox(height: 4),
              LinhaEstadoPrevisao(aspeto: aspeto),
            ],
          ],
        ),
      ),
    );
  }
}

/// Botão redondo com o nome por baixo; um só nó para o leitor de ecrã.
class _BotaoRedondo extends StatelessWidget {
  const _BotaoRedondo({
    required this.icone,
    required this.rotulo,
    required this.aoTocar,
  });

  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final esquema = Theme.of(context).colorScheme;
    return Semantics(
      container: true,
      button: true,
      label: rotulo,
      onTap: aoTocar,
      excludeSemantics: true,
      child: InkWell(
        onTap: aoTocar,
        borderRadius: BorderRadius.circular(CoresCabaz.raioCartao),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: esquema.primary,
                  shape: BoxShape.circle,
                ),
                child: Icon(icone, color: esquema.onPrimary),
              ),
              const SizedBox(height: 8),
              Text(rotulo, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

/// Limite de uma categoria: anel pequeno na cor dela, gasto e o que sobra.
class _LinhaLimite extends StatelessWidget {
  const _LinhaLimite({required this.nome, required this.linha});

  final String? nome;
  final LinhaOrcamento linha;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final esquema = tema.colorScheme;
    final titulo = nome ?? 'Categoria apagada';
    final gasto =
        '${formatarCent(linha.gastoCent)} de '
        '${formatarCent(linha.orcamentoCent)}';
    final passou = linha.nivel == NivelOrcamento.passou;
    final resto = passou
        ? 'passou ${formatarCent(-linha.faltaCent)}'
        : 'sobram ${formatarCent(linha.faltaCent)}';
    final estilo = tema.textTheme.bodyMedium?.copyWith(fontFeatures: _tabular);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$titulo: $gasto, $resto',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 30,
              child: CircularProgressIndicator(
                value: _parteGasta(linha),
                strokeWidth: 4,
                strokeAlign: BorderSide.strokeAlignInside,
                color: coresCategoria(nome, tema.brightness).realce,
                backgroundColor: CoresCabaz.of(context).pista,
              ),
            ),
            const SizedBox(width: 12),
            // Num Wrap: com letra grande, o que sobra passa para baixo.
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 4,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: tema.textTheme.bodyLarge),
                      Text(
                        gasto,
                        style: estilo?.copyWith(
                          color: esquema.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  if (passou)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: esquema.errorContainer,
                        borderRadius: BorderRadius.circular(CoresCabaz.raioKpi),
                      ),
                      child: Text(
                        resto,
                        style: estilo?.copyWith(
                          color: esquema.onErrorContainer,
                        ),
                      ),
                    )
                  else
                    Text(resto, style: estilo),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
