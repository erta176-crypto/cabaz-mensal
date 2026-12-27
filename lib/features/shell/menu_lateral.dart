import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import 'faixa_sync.dart';

/// Linha do menu lateral. A altura cresce com o texto: o nome passa para
/// outra linha em vez de ser cortado (Fase 33, Q2 A). O ativo distingue-se
/// pela pílula, pelo ícone preenchido e pelo negrito.
class ItemMenu extends StatelessWidget {
  const ItemMenu({
    super.key,
    required this.icone,
    required this.rotulo,
    required this.aoTocar,
    this.ativo = false,
  });

  final IconData icone;
  final String rotulo;
  final VoidCallback aoTocar;
  final bool ativo;

  @override
  Widget build(BuildContext context) {
    final tema = NavigationDrawerTheme.of(context);
    final estados = {if (ativo) WidgetState.selected};
    // Raio de metade da altura mínima: com uma linha é uma pílula.
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tema.tileHeight! / 2),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: MergeSemantics(
        child: Semantics(
          button: true,
          selected: ativo,
          child: Material(
            color: ativo ? tema.indicatorColor : Colors.transparent,
            shape: forma,
            child: InkWell(
              customBorder: forma,
              onTap: aoTocar,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: tema.tileHeight!),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      IconTheme.merge(
                        data: tema.iconTheme!.resolve(estados)!,
                        child: Icon(icone),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          rotulo,
                          style: tema.labelTextStyle!.resolve(estados),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Título de um grupo do menu lateral.
class TituloMenu extends StatelessWidget {
  const TituloMenu(this.texto, {super.key});

  final String texto;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(28, 12, 28, 4),
      child: Semantics(
        header: true,
        child: Text(
          texto,
          style: tema.textTheme.labelMedium?.copyWith(
            color: tema.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Última linha do menu: o estado da sincronização, sempre em texto. Abre a
/// lista do que falta enviar.
class EstadoMenu extends ConsumerWidget {
  const EstadoMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(estadoSyncProvider).value;
    if (estado == null) return const SizedBox.shrink();
    final (texto, icone) = textoSync(estado);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(indent: 28, endIndent: 28),
        ItemMenu(
          icone: icone,
          rotulo: texto,
          aoTocar: () => showDialog<void>(
            context: context,
            builder: (_) => const DialogoPendentes(),
          ),
        ),
      ],
    );
  }
}
