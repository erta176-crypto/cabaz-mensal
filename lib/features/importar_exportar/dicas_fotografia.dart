import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';

/// Se as dicas antes da fotografia devem aparecer neste aparelho (D3 da
/// Fase 31). O valor guardado é `nao_mostrar` na chave `dicas_fotografia`.
final dicasFotografiaProvider =
    Provider<
      ({Future<bool> Function() mostrar, Future<void> Function() naoMostrar})
    >(
      (ref) => (
        mostrar: () async =>
            await ref.read(baseLocalProvider).lerEstado('dicas_fotografia') !=
            'nao_mostrar',
        naoMostrar: () => ref
            .read(baseLocalProvider)
            .gravarEstado('dicas_fotografia', 'nao_mostrar'),
      ),
    );

/// Antes de abrir a câmara: mostra as dicas, se o utilizador ainda não as
/// dispensou. Devolve true quando a câmara deve abrir.
Future<bool> confirmarDicasFotografia(
  BuildContext context,
  WidgetRef ref,
) async {
  final dicas = ref.read(dicasFotografiaProvider);
  if (!await dicas.mostrar()) return true;
  if (!context.mounted) return false;
  final escolha = await showDialog<({bool abrir, bool naoMostrar})>(
    context: context,
    builder: (context) => const _DialogoDicasFotografia(comEscolha: true),
  );
  if (escolha == null || !escolha.abrir || !context.mounted) return false;
  if (escolha.naoMostrar) await dicas.naoMostrar();
  return true;
}

/// As mesmas dicas, só para ler (D4): não abre a câmara nem muda a escolha.
Future<void> mostrarDicasFotografia(BuildContext context) => showDialog<void>(
  context: context,
  builder: (context) => const _DialogoDicasFotografia(comEscolha: false),
);

class _DialogoDicasFotografia extends StatefulWidget {
  const _DialogoDicasFotografia({required this.comEscolha});

  final bool comEscolha;

  @override
  State<_DialogoDicasFotografia> createState() =>
      _DialogoDicasFotografiaState();
}

class _DialogoDicasFotografiaState extends State<_DialogoDicasFotografia> {
  static const _dicas = [
    (
      Icons.table_restaurant,
      'Estica o talão numa mesa, sobre um fundo escuro.',
    ),
    (
      Icons.light_mode,
      'Usa boa luz, sem sombras. Se o papel brilhar, desliga o flash.',
    ),
    (
      Icons.phone_android,
      'Segura o telemóvel por cima do talão, direito, sem o inclinar.',
    ),
    (Icons.crop_free, 'Apanha o talão inteiro, do nome da loja até ao total.'),
    (
      Icons.zoom_out_map,
      'Talão comprido: afasta o telemóvel até caber inteiro, mas a letra tem '
          'de se ler.',
    ),
  ];

  bool _naoMostrar = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      title: const Text('Antes de fotografar o talão'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (icone, dica) in _dicas)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(child: Icon(icone)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(dica)),
                ],
              ),
            ),
          if (widget.comEscolha)
            CheckboxListTile(
              value: _naoMostrar,
              onChanged: (v) => setState(() => _naoMostrar = v ?? false),
              title: const Text('Não mostrar outra vez'),
              controlAffinity: ListTileControlAffinity.leading,
              contentPadding: EdgeInsets.zero,
            ),
        ],
      ),
      actions: [
        if (widget.comEscolha) ...[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(context, (abrir: true, naoMostrar: _naoMostrar)),
            child: const Text('Abrir a câmara'),
          ),
        ] else
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fechar'),
          ),
      ],
    );
  }
}
