import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatos.dart';
import '../../data/providers.dart';
import '../../data/repositorios.dart';
import '../../domain/compra.dart';
import '../../domain/modelos.dart';
import 'dialogos_lista.dart';
import 'lista_logica.dart';
import 'sugestao_logica.dart';

/// Abre a folha com a sugestão da lista do mês (Fase 19, Q3 A: sempre a
/// folha, também no ecrã largo). Devolve as linhas marcadas com a quantidade
/// final, ou null se a folha for fechada sem juntar.
Future<List<(SugestaoLinha, num)>?> abrirFolhaSugestao(BuildContext context) =>
    showModalBottomSheet<List<(SugestaoLinha, num)>>(
      context: context,
      // Por cima da barra e do "+".
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const FractionallySizedBox(
        heightFactor: 0.85,
        child: _FolhaSugestao(),
      ),
    );

class _FolhaSugestao extends ConsumerStatefulWidget {
  const _FolhaSugestao();

  @override
  ConsumerState<_FolhaSugestao> createState() => _FolhaSugestaoState();
}

class _FolhaSugestaoState extends ConsumerState<_FolhaSugestao> {
  /// Marca e quantidade de cada linha, por "loja|artigo". Inicia-se uma só vez
  /// (quando os dados chegam) e mantém-se nas reconstruções seguintes.
  final _estado = <String, ({bool marcada, num qtd})>{};

  String _chave(SugestaoLinha l) => '${l.loja.id}|${l.artigo.id}';

  void _alternar(SugestaoLinha l) {
    final e = _estado[_chave(l)]!;
    setState(() => _estado[_chave(l)] = (marcada: !e.marcada, qtd: e.qtd));
  }

  Future<void> _alterarQtd(SugestaoLinha l) async {
    final e = _estado[_chave(l)]!;
    final qtd = await showDialog<num>(
      context: context,
      builder: (_) => DialogoQuantidade(
        titulo: 'Quantidade',
        artigo: l.artigo,
        inicial: e.qtd,
      ),
    );
    if (qtd == null || !mounted) return;
    setState(() => _estado[_chave(l)] = (marcada: true, qtd: qtd));
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final medias = ref.watch(sugestaoListaProvider);
    final artigos = ref.watch(artigosProvider);
    final lojas = ref.watch(lojasProvider);
    final itens = ref.watch(itensListaProvider);
    final precos = ref.watch(precosAtuaisProvider);

    final erro =
        medias.error ??
        artigos.error ??
        lojas.error ??
        itens.error ??
        precos.error;
    final pronto =
        medias.hasValue &&
        artigos.hasValue &&
        lojas.hasValue &&
        itens.hasValue &&
        precos.hasValue;

    final linhas = pronto
        ? montarSugestoes(
            medias: medias.value!,
            artigos: artigos.value!,
            lojas: lojas.value!,
            itens: itens.value!,
            precos: precos.value!,
          )
        : const <SugestaoLinha>[];
    if (pronto) {
      for (final l in linhas) {
        _estado.putIfAbsent(
          _chave(l),
          () => (marcada: l.marcadaInicial, qtd: l.qtdInicial),
        );
      }
    }

    final marcadas = <(SugestaoLinha, num)>[];
    var estimadoCent = 0;
    for (final l in linhas) {
      final e = _estado[_chave(l)]!;
      if (!e.marcada) continue;
      marcadas.add((l, e.qtd));
      final valor = valorEstimadoCent(l.artigo.unidade, e.qtd, l.precoCent);
      if (valor != null) estimadoCent += valor;
    }

    final Widget corpo;
    if (erro != null) {
      corpo = _Erro(
        mensagem: erro is ErroDados
            ? erro.mensagem
            : 'Não foi possível calcular a sugestão.',
        aoTentar: () => ref.invalidate(sugestaoListaProvider),
      );
    } else if (!pronto) {
      corpo = const Center(child: CircularProgressIndicator());
    } else if (linhas.isEmpty) {
      corpo = const _Vazio();
    } else {
      corpo = _Lista(
        linhas: linhas,
        estado: _estado,
        aoAlternar: _alternar,
        aoAlterarQtd: _alterarQtd,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
          child: Semantics(
            header: true,
            child: Text(
              'Sugerir lista do mês',
              style: tema.textTheme.titleLarge,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: Text(
            'Média das compras de 20 a 27 dos últimos 4 meses.',
            style: tema.textTheme.bodySmall,
          ),
        ),
        Expanded(child: corpo),
        if (pronto && linhas.isNotEmpty)
          _Rodape(marcadas: marcadas, estimadoCent: estimadoCent),
      ],
    );
  }
}

/// Lista agrupada por loja, pela ordem de [montarSugestoes].
class _Lista extends StatelessWidget {
  const _Lista({
    required this.linhas,
    required this.estado,
    required this.aoAlternar,
    required this.aoAlterarQtd,
  });

  final List<SugestaoLinha> linhas;
  final Map<String, ({bool marcada, num qtd})> estado;
  final void Function(SugestaoLinha) aoAlternar;
  final Future<void> Function(SugestaoLinha) aoAlterarQtd;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final grupos = <(Loja, List<SugestaoLinha>)>[];
    for (final l in linhas) {
      if (grupos.isEmpty || grupos.last.$1.id != l.loja.id) {
        grupos.add((l.loja, [l]));
      } else {
        grupos.last.$2.add(l);
      }
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 8),
      children: [
        for (final (loja, grupo) in grupos) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Semantics(
              header: true,
              child: Text(loja.nome, style: tema.textTheme.titleMedium),
            ),
          ),
          for (final l in grupo)
            _LinhaSugestao(
              linha: l,
              estado: estado,
              aoAlternar: aoAlternar,
              aoAlterarQtd: aoAlterarQtd,
            ),
        ],
      ],
    );
  }
}

class _LinhaSugestao extends StatelessWidget {
  const _LinhaSugestao({
    required this.linha,
    required this.estado,
    required this.aoAlternar,
    required this.aoAlterarQtd,
  });

  final SugestaoLinha linha;
  final Map<String, ({bool marcada, num qtd})> estado;
  final void Function(SugestaoLinha) aoAlternar;
  final Future<void> Function(SugestaoLinha) aoAlterarQtd;

  String get _chave => '${linha.loja.id}|${linha.artigo.id}';

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final e = estado[_chave]!;
    final sufixo = linha.noCarrinho
        ? ' · no carrinho: ${formatarQtd(linha.naLista!, linha.artigo.unidade)}'
        : linha.naLista != null
        ? ' · na lista: ${formatarQtd(linha.naLista!, linha.artigo.unidade)}'
        : '';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          label: linha.artigo.nome,
          child: Checkbox(
            value: e.marcada,
            onChanged: (_) => aoAlternar(linha),
          ),
        ),
        Expanded(
          child: InkWell(
            onTap: () => aoAlternar(linha),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(linha.artigo.nome, style: tema.textTheme.bodyLarge),
                  const SizedBox(height: 2),
                  Text(
                    'Comprado em ${linha.meses} de 4 meses$sufixo',
                    style: tema.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(
          height: 48,
          child: Tooltip(
            message: 'Alterar quantidade',
            child: TextButton(
              onPressed: () => aoAlterarQtd(linha),
              child: Text(formatarQtd(e.qtd, linha.artigo.unidade)),
            ),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }
}

/// Rodapé fixo: número de artigos marcados, estimado e "Juntar à lista".
class _Rodape extends StatelessWidget {
  const _Rodape({required this.marcadas, required this.estimadoCent});

  final List<(SugestaoLinha, num)> marcadas;
  final int estimadoCent;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final n = marcadas.length;
    return Material(
      color: tema.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${n == 1 ? '1 artigo' : '$n artigos'} · '
                'estimado ${formatarCent(estimadoCent)}',
                style: tema.textTheme.titleSmall?.copyWith(
                  color: tema.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: n == 0
                    ? null
                    : () => Navigator.pop(context, marcadas),
                child: const Text('Juntar à lista'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Vazio extends StatelessWidget {
  const _Vazio();

  @override
  Widget build(BuildContext context) => const Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Text(
        'Nada a sugerir: nenhum artigo foi comprado entre os dias 20 e 27 '
        'em pelo menos 2 dos últimos 4 meses.',
        textAlign: TextAlign.center,
      ),
    ),
  );
}

class _Erro extends StatelessWidget {
  const _Erro({required this.mensagem, required this.aoTentar});

  final String mensagem;
  final VoidCallback aoTentar;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(mensagem, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: aoTentar,
            child: const Text('Tentar de novo'),
          ),
        ],
      ),
    ),
  );
}
