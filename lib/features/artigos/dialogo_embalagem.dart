/// Tamanhos das embalagens de um artigo à unidade (Fase 18, bloco D).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatos.dart';
import '../../data/providers.dart';
import '../../domain/medida.dart';
import '../../domain/modelos.dart';

/// Uma linha por loja e texto do talão, com o tamanho e "Definir".
class SeccaoEmbalagens extends ConsumerWidget {
  const SeccaoEmbalagens({
    super.key,
    required this.artigo,
    required this.registos,
    required this.lojas,
  });

  final Artigo artigo;

  /// Registos do artigo, por data crescente.
  final List<RegistoPreco> registos;
  final List<Loja> lojas;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nomes = {for (final l in lojas) l.id: l.nome};
    String loja(RegistoPreco r) => nomes[r.lojaId] ?? 'Loja';
    final porChave = {
      for (final r in registos) chaveEmbalagem(r.lojaId, r.texto): r,
    };
    final linhas = porChave.entries.toList()
      ..sort((a, b) {
        final porLoja = loja(a.value).compareTo(loja(b.value));
        return porLoja != 0 ? porLoja : a.key.compareTo(b.key);
      });

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text('Embalagens', style: Theme.of(context).textTheme.titleSmall),
        for (final MapEntry(key: chave, value: r) in linhas)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: SizedBox(
              width: double.infinity,
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.texto ?? 'Sem texto do talão'),
                      Text(
                        '${loja(r)} · ${_tamanho(r)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () => _definir(context, ref, chave, r, loja(r)),
                    child: Text(
                      'Definir',
                      semanticsLabel:
                          'Definir o tamanho: ${r.texto ?? 'sem texto'}, '
                          '${loja(r)}',
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _tamanho(RegistoPreco r) {
    final m = medidaDoRegisto(r, artigo.embalagens, artigo.nome);
    if (m == null) return 'sem tamanho';
    final origem = switch (m.origem) {
      OrigemMedida.definida => '',
      OrigemMedida.texto => ' (do texto)',
      OrigemMedida.nome => ' (do nome)',
    };
    return '${formatarMedida(m.medida)}$origem';
  }

  Future<void> _definir(
    BuildContext context,
    WidgetRef ref,
    String chave,
    RegistoPreco r,
    String loja,
  ) async {
    final repositorio = ref.read(artigosRepositoryProvider);
    final resposta = await showDialog<({Medida? medida})>(
      context: context,
      builder: (_) => DialogoEmbalagem(
        descricao: '${r.texto ?? 'Sem texto do talão'} · $loja',
        atual: artigo.embalagens[chave],
      ),
    );
    if (resposta == null) return;
    await repositorio.definirEmbalagem(artigo.id, chave, resposta.medida);
  }
}

enum _Unidade {
  g('g', TipoMedida.g, 1),
  kg('kg', TipoMedida.g, 1000),
  ml('ml', TipoMedida.ml, 1),
  l('L', TipoMedida.ml, 1000);

  const _Unidade(this.rotulo, this.tipo, this.fator);
  final String rotulo;
  final TipoMedida tipo;
  final int fator;
}

/// Pede um número e a unidade. Devolve `(medida: null)` para "Limpar" e null
/// se for cancelado.
class DialogoEmbalagem extends StatefulWidget {
  const DialogoEmbalagem({super.key, required this.descricao, this.atual});

  final String descricao;

  /// O tamanho já definido à mão, se houver.
  final Medida? atual;

  @override
  State<DialogoEmbalagem> createState() => _DialogoEmbalagemState();
}

class _DialogoEmbalagemState extends State<DialogoEmbalagem> {
  late _Unidade _unidade = switch (widget.atual) {
    null => _Unidade.g,
    Medida(tipo: TipoMedida.g, :final quantidade) =>
      quantidade < 1000 ? _Unidade.g : _Unidade.kg,
    Medida(:final quantidade) => quantidade < 1000 ? _Unidade.ml : _Unidade.l,
  };
  late final _texto = TextEditingController(
    text: switch (widget.atual) {
      null => '',
      final m =>
        '${m.quantidade / _unidade.fator}'
            .replaceAll(RegExp(r'\.0$'), '')
            .replaceAll('.', ','),
    },
  );
  String? _erro;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _guardar() {
    final v = double.tryParse(_texto.text.trim().replaceAll(',', '.'));
    final quantidade = v == null || !v.isFinite
        ? 0
        : (v * _unidade.fator).round();
    if (quantidade <= 0) {
      setState(() => _erro = 'Número maior que zero (ex.: 1,5).');
      return;
    }
    Navigator.pop(context, (medida: Medida(quantidade, _unidade.tipo)));
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: const Text('Tamanho da embalagem'),
    content: SizedBox(
      width: 320,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.descricao),
          TextField(
            controller: _texto,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Tamanho',
              errorText: _erro,
              errorMaxLines: 3,
            ),
            onSubmitted: (_) => _guardar(),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<_Unidade>(
            initialValue: _unidade,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Medida'),
            items: [
              for (final u in _Unidade.values)
                DropdownMenuItem(value: u, child: Text(u.rotulo)),
            ],
            onChanged: (u) => _unidade = u ?? _unidade,
          ),
        ],
      ),
    ),
    actions: [
      if (widget.atual != null)
        TextButton(
          onPressed: () => Navigator.pop(context, (medida: null)),
          child: const Text('Limpar'),
        ),
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: _guardar, child: const Text('Guardar')),
    ],
  );
}
