/// Produto online lido pela RPC `produtos_online_atuais` (P2, decisão 0020).
/// Dinheiro em cêntimos inteiros; sem Flutter nem rede.
library;

class ProdutoOnline {
  const ProdutoOnline({
    required this.cadeia,
    required this.codigo,
    required this.nome,
    this.marca,
    required this.precoCent,
    required this.porKg,
    this.precoAntesCent,
    this.medida,
    this.promocao,
    required this.obtidoEm,
    required this.desatualizado,
  });

  /// Cadeia da loja (igual ao `slug` das lojas; por exemplo 'pingo-doce').
  final String cadeia;

  /// Código do produto no site da cadeia.
  final String codigo;
  final String nome;
  final String? marca;
  final int precoCent;

  /// O preço já é por kg.
  final bool porKg;
  final int? precoAntesCent;

  /// Texto da medida (por exemplo '0.085 Kg | 11,65 €/Kg').
  final String? medida;
  final String? promocao;

  /// Quando a Edge Function leu o preço.
  final DateTime obtidoEm;

  /// Fora da validade (calculado no servidor; D4).
  final bool desatualizado;

  factory ProdutoOnline.fromMap(Map<String, dynamic> m) => ProdutoOnline(
    cadeia: m['cadeia'] as String,
    codigo: m['codigo'] as String,
    nome: m['nome'] as String,
    marca: m['marca'] as String?,
    precoCent: (m['preco_cent'] as num).toInt(),
    porKg: m['por_kg'] as bool,
    precoAntesCent: (m['preco_antes_cent'] as num?)?.toInt(),
    medida: m['medida'] as String?,
    promocao: m['promocao'] as String?,
    obtidoEm: DateTime.parse(m['obtido_em'] as String),
    desatualizado: m['desatualizado'] as bool,
  );
}
