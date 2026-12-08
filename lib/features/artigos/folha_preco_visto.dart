/// Folha "Preço visto na loja" (Fase 28): na loja, escolher a loja, achar o
/// artigo (pelo código de barras da embalagem ou pelo nome), escrever o preço
/// e guardar. O preço conta para o preço atual, o Comparar e o "Bom preço";
/// nunca para os gastos (D10).
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formatos.dart';
import '../../data/providers.dart';
import '../../domain/modelos.dart';
import '../importar_exportar/importar_exportar_page.dart' show fotosNoAparelho;
import '../importar_exportar/previsualizacao_taloes.dart' show DialogoLigar;
import 'ler_codigo.dart';
import 'preco_visto_logica.dart';

/// Valor que os atalhos do "+" devolvem para abrir esta folha: não é um
/// caminho (D8).
const atalhoPrecoVisto = 'preco-visto';

/// A última loja escolhida nesta folha, só neste aparelho (D5): na tabela
/// `estado`, chave `preco_visto_loja`, valor `valorLojaGuardada`. Como o
/// `dicasFotografiaProvider` da Fase 31, os testes substituem-no.
final lojaPrecoVistoProvider =
    Provider<
      ({
        Future<String?> Function() ler,
        Future<void> Function(String valor) gravar,
      })
    >(
      (ref) => (
        ler: () => ref.read(baseLocalProvider).lerEstado('preco_visto_loja'),
        gravar: (valor) =>
            ref.read(baseLocalProvider).gravarEstado('preco_visto_loja', valor),
      ),
    );

/// Abre a folha. [comCodigo] só existe para os testes: fora do Android
/// (onde `fotosNoAparelho` é falso) força o botão de ler o código. Em produção
/// é null e vale o aparelho.
Future<void> abrirFolhaPrecoVisto(BuildContext context, {bool? comCodigo}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.85,
        child: _FolhaPrecoVisto(comCodigo: comCodigo),
      ),
    );

class _FolhaPrecoVisto extends ConsumerStatefulWidget {
  const _FolhaPrecoVisto({this.comCodigo});

  /// Só para os testes (ver [abrirFolhaPrecoVisto]).
  final bool? comCodigo;

  @override
  ConsumerState<_FolhaPrecoVisto> createState() => _FolhaPrecoVistoState();
}

class _FolhaPrecoVistoState extends ConsumerState<_FolhaPrecoVisto> {
  final _preco = TextEditingController();

  String? _lojaId;
  Artigo? _artigo;

  /// EAN lido que ainda não está em nenhum artigo (D4): grava-se no artigo
  /// escolhido, se ele ainda não tiver um.
  String? _eanPendente;

  /// Mensagem do código de barras (D4), com ícone e texto (D9).
  ({IconData icone, String texto})? _mensagem;

  /// Mensagem depois de guardar (D7).
  String? _guardado;

  /// Caixa da embalagem (D3): ligada por omissão.
  bool _mesmaEmbalagem = true;

  @override
  void initState() {
    super.initState();
    _lerLojaGuardada();
  }

  @override
  void dispose() {
    _preco.dispose();
    super.dispose();
  }

  /// Começa na última loja escolhida nesta folha nas últimas 2 h (D5).
  Future<void> _lerLojaGuardada() async {
    final valor = await ref.read(lojaPrecoVistoProvider).ler();
    if (!mounted) return;
    setState(() => _lojaId = lojaGuardada(valor, DateTime.now()));
  }

  void _trocar() => setState(() => _artigo = null);

  /// "Procurar pelo nome": abre o `DialogoLigar` com os artigos (D4).
  Future<void> _procurarPeloNome(List<Artigo> artigos) async {
    final escolhido = await showDialog<Artigo>(
      context: context,
      builder: (_) => DialogoLigar(artigos: artigos),
    );
    if (escolhido == null || !mounted) return;
    setState(() {
      _artigo = escolhido;
      _mensagem = null;
      _mesmaEmbalagem = true;
    });
  }

  /// "Ler código de barras" (D4): fotografa a embalagem e usa o primeiro
  /// código válido. A câmara fechada sem fotografia (null) não muda nada.
  Future<void> _lerCodigo(List<Artigo> artigos) async {
    final lidos = await ref.read(leitorCodigoProvider)();
    if (lidos == null || !mounted) return;
    final resultado = artigoPeloCodigo(lidos, artigos);
    setState(() {
      switch (resultado) {
        case ArtigoAchado(:final artigo):
          _artigo = artigo;
          _eanPendente = null;
          _mensagem = null;
          _mesmaEmbalagem = true;
        case ArtigoDesativado(:final artigo):
          _eanPendente = null;
          _mensagem = (
            icone: Icons.info_outline,
            texto:
                'O código está no artigo «${artigo.nome}», que está '
                'desativado.',
          );
        case CodigoNovo(:final ean):
          _eanPendente = ean;
          _mensagem = (
            icone: Icons.info_outline,
            texto:
                'O código $ean ainda não está em nenhum artigo. Escolhe o '
                'artigo pelo nome; o código fica guardado nele.',
          );
        case SemCodigo():
          _eanPendente = null;
          _mensagem = (
            icone: Icons.error_outline,
            texto:
                'Não consegui ler o código de barras. Põe o código direito e '
                'perto da câmara, com luz, e tenta outra vez. Ou procura '
                'pelo nome.',
          );
      }
    });
    if (resultado is CodigoNovo) await _procurarPeloNome(artigos);
  }

  /// Guarda o preço (D2, D4, D5, D7). O EAN lido grava-se no artigo
  /// escolhido só se ele ainda não tiver um; se já tiver outro, a folha diz-o
  /// e grava só o preço.
  Future<void> _guardar({
    required Loja loja,
    required Artigo artigo,
    required int precoCent,
    String? texto,
  }) async {
    final pendente = _eanPendente;
    if (pendente != null && artigo.ean == null) {
      await ref
          .read(artigosRepositoryProvider)
          .guardar(
            Artigo(
              id: artigo.id,
              nome: artigo.nome,
              categoriaId: artigo.categoriaId,
              unidade: artigo.unidade,
              ativo: artigo.ativo,
              ean: pendente,
            ),
          );
      if (!mounted) return;
    }
    final gravou = await ref
        .read(artigosRepositoryProvider)
        .registarPreco(
          artigoId: artigo.id,
          lojaId: loja.id,
          precoCent: precoCent,
          texto: texto,
        );
    if (!mounted) return;
    await ref
        .read(lojaPrecoVistoProvider)
        .gravar(valorLojaGuardada(loja.id, DateTime.now()));
    if (!mounted) return;
    setState(() {
      _guardado = gravou
          ? 'Guardado: ${artigo.nome}, ${formatarCent(precoCent)} '
                'no ${loja.nome}.'
          : 'Esse preço já estava guardado hoje.';
      _artigo = null;
      _eanPendente = null;
      _mensagem =
          pendente != null && artigo.ean != null && artigo.ean != pendente
          ? (
              icone: Icons.info_outline,
              texto:
                  'O artigo já tem o código ${artigo.ean}; este não fica '
                  'guardado.',
            )
          : null;
      _preco.clear();
      _mesmaEmbalagem = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final ativas = [
      for (final l in ref.watch(lojasProvider).value ?? const <Loja>[])
        if (!l.arquivada) l,
    ];
    // Observado para a lista estar pronta nos botões do código e do nome.
    final artigos = ref.watch(artigosProvider).value ?? const <Artigo>[];
    // A loja guardada (D5) só conta se ainda estiver ativa.
    final loja = ativas.where((l) => l.id == _lojaId).firstOrNull;
    final artigo = _artigo;
    final registos = artigo == null
        ? const <RegistoPreco>[]
        : ref.watch(registosPrecoProvider(artigo.id)).value ??
              const <RegistoPreco>[];
    final ultimo = loja == null ? null : ultimoNaLoja(registos, loja.id);
    final textoEmbalagem = loja == null
        ? null
        : textoDaEmbalagem(registos, loja.id);
    final porKg = artigo?.unidade == Unidade.kg;
    final preco = precoDoCampo(_preco.text);

    // A folha não sobe com o teclado: sem este espaço, o teclado tapava o
    // preço e "Guardar preço" (como na folha da Fase 30).
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Semantics(
              header: true,
              child: Text(
                'Preço visto na loja',
                style: tema.textTheme.titleLarge,
              ),
            ),
          ),
          if (_guardado != null) ...[
            _Mensagem(icone: Icons.check_circle_outline, texto: _guardado!),
            const SizedBox(height: 12),
          ],
          DropdownMenu<String>(
            // A chave força a reconstrução quando a loja inicial muda (a
            // leitura guardada chega depois da 1.ª frame).
            key: ValueKey('loja-${loja?.id}'),
            label: const Text('Loja'),
            hintText: 'Escolhe a loja',
            expandedInsets: EdgeInsets.zero,
            initialSelection: loja?.id,
            onSelected: (v) => setState(() {
              _lojaId = v;
              _mesmaEmbalagem = true;
            }),
            dropdownMenuEntries: [
              for (final l in ativas)
                DropdownMenuEntry(value: l.id, label: l.nome),
            ],
          ),
          const SizedBox(height: 12),
          if (artigo == null)
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                if (widget.comCodigo ?? fotosNoAparelho)
                  OutlinedButton.icon(
                    onPressed: () => _lerCodigo(artigos),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: const Text('Ler código de barras'),
                  ),
                OutlinedButton.icon(
                  onPressed: () => _procurarPeloNome(artigos),
                  icon: const Icon(Icons.search),
                  label: const Text('Procurar pelo nome'),
                ),
              ],
            )
          else
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Artigo: ${artigo.nome}'),
              trailing: TextButton(
                onPressed: _trocar,
                child: const Text('Trocar'),
              ),
            ),
          if (_mensagem != null) ...[
            _Mensagem(icone: _mensagem!.icone, texto: _mensagem!.texto),
            const SizedBox(height: 8),
          ],
          if (loja != null && artigo != null) ...[
            Text(
              ultimo == null
                  ? 'Ainda sem preço nesta loja.'
                  : 'Último preço nesta loja: ${formatarCent(ultimo.precoCent)} '
                        'a ${formatarData(ultimo.data)}.',
            ),
            if (textoEmbalagem != null)
              CheckboxListTile(
                value: _mesmaEmbalagem,
                onChanged: (v) => setState(() => _mesmaEmbalagem = v ?? false),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Mesma embalagem do último talão: «$textoEmbalagem»',
                ),
              ),
          ],
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('preco'),
            controller: _preco,
            decoration: InputDecoration(
              labelText: 'Preço',
              suffixText: porKg ? '€/kg' : '€',
              helperText: porKg ? 'Preço por kg da etiqueta' : null,
              errorText: _preco.text.isNotEmpty && preco == null
                  ? 'Valor inválido (ex.: 1,29).'
                  : null,
            ),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: loja == null || artigo == null || preco == null
                ? null
                : () => _guardar(
                    loja: loja,
                    artigo: artigo,
                    precoCent: preco,
                    texto: textoEmbalagem != null && _mesmaEmbalagem
                        ? textoEmbalagem
                        : null,
                  ),
            child: const Text('Guardar preço'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
        ],
      ),
    );
  }
}

/// Uma mensagem da folha com ícone e texto (D9: nunca só cor).
class _Mensagem extends StatelessWidget {
  const _Mensagem({required this.icone, required this.texto});

  final IconData icone;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(child: Icon(icone)),
        const SizedBox(width: 12),
        Expanded(child: Text(texto, style: tema.textTheme.bodyMedium)),
      ],
    );
  }
}
