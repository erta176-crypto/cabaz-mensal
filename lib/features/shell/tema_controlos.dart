import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/tema.dart';
import '../../data/providers.dart';
import '../../domain/preferencias.dart';

/// Botão sol/lua do menu lateral: troca entre claro e escuro (deixa de
/// seguir o sistema).
class BotaoTema extends ConsumerWidget {
  const BotaoTema({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final escuro = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      icon: Icon(escuro ? Icons.light_mode : Icons.dark_mode),
      style: estiloBotaoSobreGradiente(CoresCabaz.of(context)),
      tooltip: escuro ? 'Mudar para modo claro' : 'Mudar para modo escuro',
      onPressed: () => ref
          .read(temaProvider.notifier)
          .escolher(escuro ? ModoTema.claro : ModoTema.escuro),
    );
  }
}

/// Menu "Tema" das Definições: Sistema, Claro ou Escuro.
class MenuTema extends ConsumerWidget {
  const MenuTema({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final atual = ref.watch(temaProvider);
    return DropdownButtonFormField<ModoTema>(
      // A chave reconstrói o menu quando a escolha guardada chega.
      key: ValueKey(atual),
      initialValue: atual,
      decoration: const InputDecoration(labelText: 'Tema'),
      items: [
        for (final m in ModoTema.values)
          DropdownMenuItem(value: m, child: Text(m.rotulo)),
      ],
      onChanged: (m) {
        if (m != null) ref.read(temaProvider.notifier).escolher(m);
      },
    );
  }
}

/// Menu "Espaço do texto" das Definições: Normal ou Amplo (decisão 0022).
class MenuEspacamento extends ConsumerWidget {
  const MenuEspacamento({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final atual = ref.watch(espacamentoProvider);
    return DropdownButtonFormField<EspacamentoTexto>(
      // A chave reconstrói o menu quando a escolha guardada chega.
      key: ValueKey(atual),
      initialValue: atual,
      decoration: const InputDecoration(labelText: 'Espaço do texto'),
      items: [
        for (final e in EspacamentoTexto.values)
          DropdownMenuItem(value: e, child: Text(e.rotulo)),
      ],
      onChanged: (e) {
        if (e != null) ref.read(espacamentoProvider.notifier).escolher(e);
      },
    );
  }
}

/// Aplica o espaço "Amplo" (decisão 0022): linhas a 1,5 × a letra, +1,5 px
/// entre letras e +3 px entre palavras. "Normal" devolve o filho sem nada,
/// para não tapar o que o sistema já pedir.
class EspacoDoTexto extends ConsumerWidget {
  const EspacoDoTexto({super.key, required this.child});

  final Widget child;

  static const _alturaDaLinha = 1.5;
  static const _espacoEntreLetras = 1.5;
  static const _espacoEntrePalavras = 3.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(espacamentoProvider) != EspacamentoTexto.amplo) {
      return child;
    }
    return MediaQuery.applyTextStyleOverrides(
      lineHeightScaleFactorOverride: _alturaDaLinha,
      letterSpacingOverride: _espacoEntreLetras,
      wordSpacingOverride: _espacoEntrePalavras,
      paragraphSpacingOverride: null,
      child: child,
    );
  }
}
