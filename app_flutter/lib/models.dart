enum PerfilUsuario { administrador, cliente }

class Usuario {
  const Usuario({
    required this.id,
    required this.nome,
    required this.email,
    required this.perfil,
    required this.ativo,
  });

  final int id;
  final String nome;
  final String email;
  final PerfilUsuario perfil;
  final bool ativo;

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
        id: (json['id'] as num).toInt(),
        nome: json['nome'] as String,
        email: json['email'] as String,
        perfil: (json['perfil'] as String).toUpperCase() == 'ADMINISTRADOR'
            ? PerfilUsuario.administrador
            : PerfilUsuario.cliente,
        ativo: json['ativo'] as bool? ?? false,
      );
}

class PerfilCliente {
  const PerfilCliente({
    required this.id,
    required this.nome,
    required this.email,
    required this.cnpj,
    required this.telefone,
    required this.rua,
    required this.numero,
    required this.bairro,
    required this.cidade,
    required this.cep,
  });

  final int id;
  final String nome;
  final String email;
  final String cnpj;
  final String telefone;
  final String rua;
  final String numero;
  final String bairro;
  final String cidade;
  final String cep;

  factory PerfilCliente.fromJson(Map<String, dynamic> json) => PerfilCliente(
        id: (json['id'] as num).toInt(),
        nome: json['nome'] as String,
        email: json['email'] as String,
        cnpj: json['cnpj'] as String,
        telefone: json['telefone'] as String,
        rua: json['rua'] as String,
        numero: json['numero'] as String,
        bairro: json['bairro'] as String,
        cidade: json['cidade'] as String,
        cep: json['cep'] as String,
      );
}

class PrecoProduto {
  const PrecoProduto({
    required this.id,
    required this.unidade,
    required this.precoCompra,
    required this.precoVenda,
    this.dataInicio,
    this.dataFim,
  });

  final int id;
  final String unidade;
  final double precoCompra;
  final double precoVenda;
  final DateTime? dataInicio;
  final DateTime? dataFim;

  factory PrecoProduto.fromJson(Map<String, dynamic> json) => PrecoProduto(
        id: (json['id'] as num?)?.toInt() ?? 0,
        unidade: json['unidade'] as String,
        precoCompra: (json['precoCompra'] as num?)?.toDouble() ?? 0,
        precoVenda: (json['precoVenda'] as num).toDouble(),
        dataInicio:
            DateTime.tryParse(json['dataInicio']?.toString() ?? '')?.toLocal(),
        dataFim:
            DateTime.tryParse(json['dataFim']?.toString() ?? '')?.toLocal(),
      );
}

class EnderecoEntrega {
  const EnderecoEntrega({
    required this.rua,
    required this.numero,
    required this.bairro,
    required this.cidade,
    required this.cep,
    this.complemento = '',
  });

  final String rua;
  final String numero;
  final String bairro;
  final String cidade;
  final String cep;
  final String complemento;

  String get resumo =>
      '$rua, $numero${complemento.isEmpty ? '' : ' - $complemento'}, $bairro, $cidade - CEP $cep';

  Map<String, dynamic> toJson() => {
        'rua': rua,
        'numero': numero,
        'bairro': bairro,
        'cidade': cidade,
        'cep': cep,
        'complemento': complemento,
      };

  factory EnderecoEntrega.fromJson(Map<String, dynamic> json) =>
      EnderecoEntrega(
        rua: json['rua'] as String? ?? '',
        numero: json['numero'] as String? ?? '',
        bairro: json['bairro'] as String? ?? '',
        cidade: json['cidade'] as String? ?? '',
        cep: json['cep'] as String? ?? '',
        complemento: json['complemento'] as String? ?? '',
      );
}

class Produto {
  const Produto({
    required this.id,
    required this.codigo,
    required this.nome,
    required this.descricao,
    required this.imagem,
    required this.ativo,
    required this.precos,
  });

  final int id;
  final String codigo;
  final String nome;
  final String descricao;
  final String imagem;
  final bool ativo;
  final List<PrecoProduto> precos;

  factory Produto.fromJson(Map<String, dynamic> json) => Produto(
        id: (json['id'] as num).toInt(),
        codigo: json['codigo'] as String? ?? '',
        nome: json['nome'] as String,
        descricao: json['descricao'] as String? ?? '',
        imagem: json['imagem'] as String? ?? json['imagemUrl'] as String? ?? '',
        ativo: json['ativo'] as bool? ?? true,
        precos: ((json['precos'] as List?) ?? const [])
            .map((item) => PrecoProduto.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
}

class Cliente {
  const Cliente({
    required this.id,
    required this.nome,
    required this.email,
    required this.cnpj,
    required this.cidade,
    this.telefone = '',
    this.vendasBloqueadas = false,
  });

  final int id;
  final String nome;
  final String email;
  final String cnpj;
  final String cidade;
  final String telefone;
  final bool vendasBloqueadas;

  factory Cliente.fromJson(Map<String, dynamic> json) => Cliente(
        id: ((json['id'] ?? json['usuarioId']) as num).toInt(),
        nome: json['nome'] as String,
        email: json['email'] as String? ?? '',
        cnpj: json['cnpj'] as String? ?? '',
        cidade: json['cidade'] as String? ?? '',
        telefone: json['telefone'] as String? ?? '',
        vendasBloqueadas: json['vendasBloqueadas'] as bool? ?? false,
      );
}

class ClientePendente {
  const ClientePendente({
    required this.usuarioId,
    required this.nome,
    required this.email,
    required this.cnpj,
    required this.cidade,
  });

  final int usuarioId;
  final String nome;
  final String email;
  final String cnpj;
  final String cidade;

  factory ClientePendente.fromJson(Map<String, dynamic> json) =>
      ClientePendente(
        usuarioId: (json['usuarioId'] as num).toInt(),
        nome: json['nome'] as String,
        email: json['email'] as String,
        cnpj: json['cnpj'] as String,
        cidade: json['cidade'] as String? ?? '',
      );
}

class ItemCarrinho {
  ItemCarrinho({
    required this.produto,
    required this.preco,
    this.quantidade = 1,
  });

  final Produto produto;
  PrecoProduto preco;
  int quantidade;

  double get total => preco.precoVenda * quantidade;
}

class ItemPedido {
  const ItemPedido({
    required this.nome,
    required this.unidade,
    required this.quantidade,
    required this.valorUnitario,
    required this.valorTotal,
  });

  final String nome;
  final String unidade;
  final double quantidade;
  final double valorUnitario;
  final double valorTotal;

  factory ItemPedido.fromJson(Map<String, dynamic> json) => ItemPedido(
        nome: json['nome'] as String? ?? '',
        unidade: json['unidade'] as String? ?? '',
        quantidade: (json['quantidade'] as num).toDouble(),
        valorUnitario: (json['valorUnitario'] as num).toDouble(),
        valorTotal: (json['valorTotal'] as num).toDouble(),
      );
}

class Pedido {
  const Pedido({
    required this.id,
    required this.clienteId,
    required this.dataPedido,
    required this.status,
    required this.valorTotal,
    required this.itens,
  });

  final int id;
  final int clienteId;
  final DateTime dataPedido;
  final String status;
  final double valorTotal;
  final List<ItemPedido> itens;

  Pedido withStatus(String value) => Pedido(
        id: id,
        clienteId: clienteId,
        dataPedido: dataPedido,
        status: value,
        valorTotal: valorTotal,
        itens: itens,
      );

  factory Pedido.fromJson(Map<String, dynamic> json) => Pedido(
        id: (json['id'] as num).toInt(),
        clienteId: (json['clienteId'] as num?)?.toInt() ?? 0,
        dataPedido:
            DateTime.tryParse(json['dataPedido'].toString())?.toLocal() ??
                DateTime.now(),
        status: json['status'] as String? ?? 'REALIZADO',
        valorTotal: (json['valorTotal'] as num).toDouble(),
        itens: ((json['itens'] as List?) ?? const [])
            .map((item) => ItemPedido.fromJson(item as Map<String, dynamic>))
            .toList(),
      );
}

class NotificacaoPedido {
  const NotificacaoPedido({
    required this.id,
    required this.pedidoId,
    required this.status,
    required this.data,
    this.titulo,
    this.mensagem,
  });

  final int id;
  final int pedidoId;
  final String status;
  final DateTime data;
  final String? titulo;
  final String? mensagem;

  factory NotificacaoPedido.fromJson(Map<String, dynamic> json) =>
      NotificacaoPedido(
        id: (json['id'] as num).toInt(),
        pedidoId: (json['pedidoId'] as num).toInt(),
        status: json['status'] as String,
        data: DateTime.tryParse(json['data'].toString())?.toLocal() ??
            DateTime.now(),
        titulo: json['titulo'] as String?,
        mensagem: json['mensagem'] as String?,
      );
}

class BloqueioVenda {
  const BloqueioVenda({required this.bloqueado, required this.mensagem});
  final bool bloqueado;
  final String mensagem;

  factory BloqueioVenda.fromJson(Map<String, dynamic> json) => BloqueioVenda(
        bloqueado: json['bloqueado'] as bool? ?? false,
        mensagem: json['mensagem'] as String? ?? '',
      );
}
