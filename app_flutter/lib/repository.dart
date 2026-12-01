import 'dart:async';
import 'dart:convert';

import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'models.dart';

const demoMode = bool.fromEnvironment('DEMO_MODE', defaultValue: true);
const apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://10.0.2.2:8080/api',
);

abstract interface class HortiRepository {
  Future<Usuario> login(String email, String senha);
  Future<Usuario> loginGoogle();
  Future<void> cadastrarCliente(Map<String, dynamic> dados);
  Future<PerfilCliente> obterPerfilCliente();
  Future<PerfilCliente> atualizarPerfilCliente(Map<String, dynamic> dados);
  Future<Usuario> obterPerfilAdministrador();
  Future<Usuario> atualizarPerfilAdministrador(Map<String, dynamic> dados);
  Future<List<Produto>> listarProdutos();
  Future<List<Cliente>> listarClientes();
  Future<List<ClientePendente>> listarPendentes();
  Future<void> aprovarCliente(int usuarioId);
  Future<void> atualizarCliente(int clienteId, Map<String, dynamic> dados);
  Future<void> bloquearVendasCliente(int clienteId, bool bloqueado);
  Future<void> salvarProduto(Map<String, dynamic> dados);
  Future<void> atualizarProduto(int produtoId, Map<String, dynamic> dados);
  Future<void> excluirProduto(int produtoId);
  Future<void> salvarPrecosProduto(int produtoId, List<PrecoProduto> precos);
  Future<List<PrecoProduto>> listarHistoricoPrecos(int produtoId);
  Future<EnderecoEntrega> obterEnderecoEntrega();
  Future<void> criarPedidoParaCliente(int clienteId, List<ItemCarrinho> itens,
      {EnderecoEntrega? endereco});
  Future<List<Pedido>> listarPedidosCliente();
  Future<List<Pedido>> listarPedidosDoCliente(int clienteId);
  Future<List<NotificacaoPedido>> listarNotificacoes();
  Future<List<NotificacaoPedido>> listarNotificacoesAdmin();
  Future<BloqueioVenda> verificarBloqueioVenda();
  Future<void> atualizarStatusPedido(int pedidoId, String status);
  Future<void> logout();
}

class ApiRepository implements HortiRepository {
  ApiRepository({http.Client? client}) : _client = client ?? http.Client();
  final http.Client _client;

  Future<Map<String, String>> _headers() async {
    final token = (await SharedPreferences.getInstance()).getString('token');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> _request(String method, String path,
      {Object? body}) async {
    final abort = Completer<void>();
    final request = http.AbortableRequest(
      method,
      Uri.parse('$apiUrl$path'),
      abortTrigger: abort.future,
    )..headers.addAll(await _headers());
    if (body != null) request.bodyBytes = utf8.encode(jsonEncode(body));

    return _client.send(request).then(http.Response.fromStream).timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        abort.complete();
        throw TimeoutException(
          method == 'POST' && path == '/pedidos'
              ? 'A confirmação demorou. Confira o histórico antes de reenviar.'
              : 'A API demorou para responder.',
        );
      },
    );
  }

  dynamic _decode(http.Response response) {
    final body = response.body.isEmpty
        ? null
        : jsonDecode(utf8.decode(response.bodyBytes));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = body is Map
          ? body['mensagem'] ?? body['message'] ?? body['detail']
          : null;
      throw Exception(message ?? 'Não foi possível concluir a operação.');
    }
    return body;
  }

  Future<Usuario> _saveSession(Map<String, dynamic> json) async {
    await (await SharedPreferences.getInstance()).setString(
      'token',
      json['token'] as String,
    );
    return Usuario.fromJson(json['usuario'] as Map<String, dynamic>);
  }

  @override
  Future<Usuario> login(String email, String senha) async {
    final response = await _request(
      'POST',
      '/auth/login',
      body: {'email': email, 'senha': senha},
    );
    return _saveSession(_decode(response) as Map<String, dynamic>);
  }

  @override
  Future<Usuario> loginGoogle() async {
    final account =
        await GoogleSignIn(scopes: const ['email', 'profile']).signIn();
    if (account == null) throw Exception('Login cancelado.');
    final authentication = await account.authentication;
    final response = await _request(
      'POST',
      '/auth/google',
      body: {'idToken': authentication.idToken},
    );
    return _saveSession(_decode(response) as Map<String, dynamic>);
  }

  @override
  Future<void> cadastrarCliente(Map<String, dynamic> dados) async {
    _decode(
      await _request(
        'POST',
        '/auth/cadastro',
        body: dados,
      ),
    );
  }

  @override
  Future<PerfilCliente> obterPerfilCliente() async {
    final json =
        _decode(await _request('GET', '/perfil')) as Map<String, dynamic>;
    return PerfilCliente.fromJson(json);
  }

  @override
  Future<PerfilCliente> atualizarPerfilCliente(
    Map<String, dynamic> dados,
  ) async {
    final json = _decode(await _request(
      'PUT',
      '/perfil',
      body: dados,
    )) as Map<String, dynamic>;
    final token = json['token'] as String?;
    if (token != null) {
      await (await SharedPreferences.getInstance()).setString('token', token);
    }
    return PerfilCliente.fromJson(json);
  }

  @override
  Future<Usuario> obterPerfilAdministrador() async {
    final json = _decode(await _request(
      'GET',
      '/perfil/administrador',
    )) as Map<String, dynamic>;
    return Usuario.fromJson(json);
  }

  @override
  Future<Usuario> atualizarPerfilAdministrador(
    Map<String, dynamic> dados,
  ) async {
    final json = _decode(await _request(
      'PUT',
      '/perfil/administrador',
      body: dados,
    )) as Map<String, dynamic>;
    final token = json['token'] as String?;
    if (token != null) {
      await (await SharedPreferences.getInstance()).setString('token', token);
    }
    return Usuario.fromJson(json['usuario'] as Map<String, dynamic>);
  }

  @override
  Future<List<Produto>> listarProdutos() async {
    final json = _decode(
      await _request(
        'GET',
        '/produtos',
      ),
    ) as List;
    return json
        .map((item) => Produto.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Cliente>> listarClientes() async {
    final json = _decode(
      await _request(
        'GET',
        '/admin/usuarios/clientes',
      ),
    ) as List;
    return json
        .map((item) => Cliente.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<ClientePendente>> listarPendentes() async {
    final json = _decode(
      await _request(
        'GET',
        '/admin/usuarios/pendentes',
      ),
    ) as List;
    return json
        .map((item) => ClientePendente.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<void> aprovarCliente(int usuarioId) async => _decode(
        await _request(
          'PATCH',
          '/admin/usuarios/$usuarioId/aprovar',
        ),
      );

  @override
  Future<void> atualizarCliente(
    int clienteId,
    Map<String, dynamic> dados,
  ) async =>
      _decode(await _request(
        'PUT',
        '/admin/usuarios/clientes/$clienteId',
        body: dados,
      ));

  @override
  Future<void> bloquearVendasCliente(int clienteId, bool bloqueado) async =>
      _decode(await _request(
        'PATCH',
        '/admin/usuarios/clientes/$clienteId/bloqueio-vendas',
        body: {'bloqueado': bloqueado},
      ));

  @override
  Future<void> salvarProduto(Map<String, dynamic> dados) async => _decode(
        await _request(
          'POST',
          '/produtos',
          body: dados,
        ),
      );

  @override
  Future<void> atualizarProduto(
    int produtoId,
    Map<String, dynamic> dados,
  ) async =>
      _decode(
        await _request(
          'PUT',
          '/produtos/$produtoId',
          body: dados,
        ),
      );

  @override
  Future<void> excluirProduto(int produtoId) async =>
      _decode(await _request('DELETE', '/produtos/$produtoId'));

  @override
  Future<void> salvarPrecosProduto(
    int produtoId,
    List<PrecoProduto> precos,
  ) async =>
      _decode(
        await _request(
          'PUT',
          '/produtos/$produtoId/precos',
          body: {
            'precos': precos
                .map(
                  (preco) => {
                    'id': preco.id,
                    'unidade': preco.unidade,
                    'precoCompra': preco.precoCompra,
                    'precoVenda': preco.precoVenda,
                    'dataInicio': preco.dataInicio?.toIso8601String(),
                    'dataFim': preco.dataFim?.toIso8601String(),
                  },
                )
                .toList(),
          },
        ),
      );

  @override
  Future<List<PrecoProduto>> listarHistoricoPrecos(int produtoId) async {
    final json = _decode(await _request(
      'GET',
      '/produtos/$produtoId/precos/historico',
    )) as List;
    return json
        .map((item) => PrecoProduto.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<EnderecoEntrega> obterEnderecoEntrega() async {
    final json = _decode(await _request(
      'GET',
      '/pedidos/endereco',
    )) as Map<String, dynamic>;
    return EnderecoEntrega.fromJson(json);
  }

  @override
  Future<void> criarPedidoParaCliente(int clienteId, List<ItemCarrinho> itens,
          {EnderecoEntrega? endereco}) async =>
      _decode(
        await _request(
          'POST',
          '/pedidos',
          body: {
            'clienteId': clienteId,
            'itens': itens
                .map(
                  (item) => {
                    'produtoId': item.produto.id,
                    'precoProdutoId': item.preco.id,
                    'quantidade': item.quantidade,
                  },
                )
                .toList(),
            if (endereco != null) 'endereco': endereco.toJson(),
          },
        ),
      );

  @override
  Future<List<Pedido>> listarPedidosCliente() async {
    final json = _decode(await _request(
      'GET',
      '/pedidos',
    )) as List;
    return json
        .map((item) => Pedido.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<Pedido>> listarPedidosDoCliente(int clienteId) async {
    final json = _decode(await _request(
      'GET',
      '/admin/clientes/$clienteId/pedidos',
    )) as List;
    return json
        .map((item) => Pedido.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<NotificacaoPedido>> listarNotificacoes() async {
    final json = _decode(await _request(
      'GET',
      '/pedidos/notificacoes',
    )) as List;
    return json
        .map((item) => NotificacaoPedido.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<List<NotificacaoPedido>> listarNotificacoesAdmin() async {
    final json = _decode(await _request(
      'GET',
      '/admin/notificacoes',
    )) as List;
    return json
        .map((item) => NotificacaoPedido.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<BloqueioVenda> verificarBloqueioVenda() async {
    final json = _decode(await _request(
      'GET',
      '/pedidos/bloqueio',
    )) as Map<String, dynamic>;
    return BloqueioVenda.fromJson(json);
  }

  @override
  Future<void> atualizarStatusPedido(int pedidoId, String status) async =>
      _decode(await _request(
        'PATCH',
        '/admin/pedidos/$pedidoId/status',
        body: {'status': status},
      ));

  @override
  Future<void> logout() async {
    await (await SharedPreferences.getInstance()).remove('token');
    await GoogleSignIn().signOut();
  }
}

class DemoRepository implements HortiRepository {
  final List<Pedido> _orders = [];
  final List<NotificacaoPedido> _notifications = [];
  final List<NotificacaoPedido> _adminNotifications = [];
  final Map<int, List<PrecoProduto>> _priceHistory = {};
  EnderecoEntrega _address = const EnderecoEntrega(
    rua: 'Rua das Flores',
    numero: '123',
    bairro: 'Centro',
    cidade: 'Brusque',
    cep: '88350-500',
  );
  PerfilCliente _profile = const PerfilCliente(
    id: 2,
    nome: 'Mercado Brusque',
    email: 'cliente@horti.com',
    cnpj: '34.953.930/0001-81',
    telefone: '(47) 99999-0000',
    rua: 'Rua das Flores',
    numero: '123',
    bairro: 'Centro',
    cidade: 'Brusque',
    cep: '88350-500',
  );
  Usuario _adminProfile = const Usuario(
    id: 1,
    nome: 'Administrador Horti',
    email: 'admin@horti.com',
    perfil: PerfilUsuario.administrador,
    ativo: true,
  );
  final List<Produto> _products = [
    const Produto(
      id: 1,
      codigo: '1',
      nome: 'Tomate Salada',
      descricao: 'Tomate fresco selecionado',
      imagem: 'assets/products/tomate_salada.jpg',
      ativo: true,
      precos: [
        PrecoProduto(id: 1, unidade: 'KG', precoCompra: 4.2, precoVenda: 6.5),
        PrecoProduto(
          id: 2,
          unidade: 'CAIXA',
          precoCompra: 70,
          precoVenda: 89.9,
        ),
      ],
    ),
    const Produto(
      id: 2,
      codigo: '2',
      nome: 'Tomate Italiano',
      descricao: 'Ideal para molhos',
      imagem: 'assets/products/tomate_italiano.jpg',
      ativo: true,
      precos: [
        PrecoProduto(id: 3, unidade: 'KG', precoCompra: 4.8, precoVenda: 7.2),
      ],
    ),
    const Produto(
      id: 3,
      codigo: '3',
      nome: 'Brócolis Ninja',
      descricao: 'Unidades frescas',
      imagem: 'assets/products/brocolis.jpg',
      ativo: true,
      precos: [
        PrecoProduto(
          id: 4,
          unidade: 'UNIDADE',
          precoCompra: 4,
          precoVenda: 6.9,
        ),
      ],
    ),
    const Produto(
      id: 4,
      codigo: '4',
      nome: 'Cenoura Brasília',
      descricao: 'Cenoura selecionada',
      imagem: 'assets/products/cenoura.jpg',
      ativo: true,
      precos: [
        PrecoProduto(id: 5, unidade: 'KG', precoCompra: 3.2, precoVenda: 5.4),
        PrecoProduto(id: 6, unidade: 'DEZ_KG', precoCompra: 29, precoVenda: 48),
      ],
    ),
    const Produto(
      id: 5,
      codigo: '5',
      nome: 'Berinjela',
      descricao: 'Berinjela fresca',
      imagem: 'assets/products/berinjela.jpg',
      ativo: true,
      precos: [
        PrecoProduto(id: 7, unidade: 'KG', precoCompra: 4.5, precoVenda: 7.8),
      ],
    ),
    const Produto(
      id: 6,
      codigo: '6',
      nome: 'Pimentão Vermelho',
      descricao: 'Pimentão selecionado',
      imagem: 'assets/products/pimentao_vermelho.jpg',
      ativo: true,
      precos: [
        PrecoProduto(id: 8, unidade: 'KG', precoCompra: 8, precoVenda: 12.9),
        PrecoProduto(
          id: 9,
          unidade: 'MEIA_CAIXA',
          precoCompra: 40,
          precoVenda: 59.9,
        ),
      ],
    ),
  ];

  final List<Cliente> _clients = [
    const Cliente(
      id: 2,
      nome: 'Mercado Brusque',
      email: 'compras@mercadobrusque.com',
      cnpj: '34.953.930/0001-81',
      cidade: 'Brusque',
      telefone: '(47) 99999-0000',
    ),
    const Cliente(
      id: 3,
      nome: 'Hortifruti Bom Preço',
      email: 'pedidos@bompreco.com',
      cnpj: '45.234.567/0001-20',
      cidade: 'Itajaí',
      telefone: '(47) 98888-0000',
    ),
    const Cliente(
      id: 4,
      nome: 'Restaurante Sabor da Terra',
      email: 'compras@sabordaterra.com',
      cnpj: '98.765.432/0001-10',
      cidade: 'Blumenau',
      telefone: '(47) 97777-0000',
    ),
    const Cliente(
      id: 5,
      nome: 'Empório Vale Verde',
      email: 'contato@valeverde.com',
      cnpj: '22.456.789/0001-44',
      cidade: 'Joinville',
      telefone: '(47) 96666-0000',
    ),
  ];

  final List<ClientePendente> _pending = [
    const ClientePendente(
      usuarioId: 12,
      nome: 'Mercado São José',
      email: 'contato@mercadosj.com',
      cnpj: '12.345.678/0001-90',
      cidade: 'Salvador',
    ),
    const ClientePendente(
      usuarioId: 13,
      nome: 'Restaurante Sabor da Terra',
      email: 'compras@sabordaterra.com',
      cnpj: '98.765.432/0001-10',
      cidade: 'Salvador',
    ),
  ];

  @override
  Future<Usuario> login(String email, String senha) async {
    if (senha.length < 6) {
      throw Exception('A senha deve possuir pelo menos 6 caracteres.');
    }
    final admin = email.toLowerCase() == _adminProfile.email.toLowerCase();
    if (admin) {
      _adminProfile = Usuario(
        id: _adminProfile.id,
        nome: _adminProfile.nome,
        email: email,
        perfil: PerfilUsuario.administrador,
        ativo: true,
      );
    }
    if (!admin) {
      _profile = PerfilCliente(
        id: _profile.id,
        nome: _profile.nome,
        email: email,
        cnpj: _profile.cnpj,
        telefone: _profile.telefone,
        rua: _profile.rua,
        numero: _profile.numero,
        bairro: _profile.bairro,
        cidade: _profile.cidade,
        cep: _profile.cep,
      );
    }
    return Usuario(
      id: admin ? 1 : 2,
      nome: admin ? _adminProfile.nome : 'Mercado Brusque',
      email: email,
      perfil: admin ? PerfilUsuario.administrador : PerfilUsuario.cliente,
      ativo: true,
    );
  }

  @override
  Future<Usuario> loginGoogle() async {
    _profile = PerfilCliente(
      id: _profile.id,
      nome: _profile.nome,
      email: 'cliente@gmail.com',
      cnpj: _profile.cnpj,
      telefone: _profile.telefone,
      rua: _profile.rua,
      numero: _profile.numero,
      bairro: _profile.bairro,
      cidade: _profile.cidade,
      cep: _profile.cep,
    );
    return const Usuario(
      id: 2,
      nome: 'Mercado Brusque',
      email: 'cliente@gmail.com',
      perfil: PerfilUsuario.cliente,
      ativo: true,
    );
  }

  @override
  Future<void> cadastrarCliente(Map<String, dynamic> dados) async {}

  @override
  Future<PerfilCliente> obterPerfilCliente() async => _profile;

  @override
  Future<PerfilCliente> atualizarPerfilCliente(
    Map<String, dynamic> dados,
  ) async {
    _profile = PerfilCliente(
      id: _profile.id,
      nome: _profile.nome,
      email: dados['email'] as String,
      cnpj: _profile.cnpj,
      telefone: dados['telefone'] as String,
      rua: dados['rua'] as String,
      numero: dados['numero'] as String,
      bairro: dados['bairro'] as String,
      cidade: dados['cidade'] as String,
      cep: dados['cep'] as String,
    );
    _address = EnderecoEntrega(
      rua: _profile.rua,
      numero: _profile.numero,
      bairro: _profile.bairro,
      cidade: _profile.cidade,
      cep: _profile.cep,
    );
    return _profile;
  }

  @override
  Future<Usuario> obterPerfilAdministrador() async => _adminProfile;

  @override
  Future<Usuario> atualizarPerfilAdministrador(
    Map<String, dynamic> dados,
  ) async {
    _adminProfile = Usuario(
      id: _adminProfile.id,
      nome: dados['nome'] as String,
      email: dados['email'] as String,
      perfil: PerfilUsuario.administrador,
      ativo: _adminProfile.ativo,
    );
    return _adminProfile;
  }

  @override
  Future<List<Produto>> listarProdutos() async {
    return List.unmodifiable(_products);
  }

  @override
  Future<List<Cliente>> listarClientes() async {
    return List.unmodifiable(_clients);
  }

  @override
  Future<List<ClientePendente>> listarPendentes() async =>
      List.unmodifiable(_pending);

  @override
  Future<void> aprovarCliente(int usuarioId) async {
    final index = _pending.indexWhere((item) => item.usuarioId == usuarioId);
    if (index < 0) return;
    final approved = _pending.removeAt(index);
    if (_clients.any((client) => client.id == usuarioId)) return;
    _clients.add(
      Cliente(
        id: approved.usuarioId,
        nome: approved.nome,
        email: approved.email,
        cnpj: approved.cnpj,
        cidade: approved.cidade,
      ),
    );
  }

  @override
  Future<void> atualizarCliente(
    int clienteId,
    Map<String, dynamic> dados,
  ) async {
    final index = _clients.indexWhere((client) => client.id == clienteId);
    if (index < 0) throw StateError('Cliente não encontrado.');
    final client = _clients[index];
    _clients[index] = Cliente(
      id: client.id,
      nome: dados['nome'] as String,
      email: dados['email'] as String,
      cnpj: dados['cnpj'] as String,
      cidade: dados['cidade'] as String,
      telefone: dados['telefone'] as String,
      vendasBloqueadas: client.vendasBloqueadas,
    );
  }

  @override
  Future<void> bloquearVendasCliente(int clienteId, bool bloqueado) async {
    final index = _clients.indexWhere((client) => client.id == clienteId);
    if (index < 0) throw StateError('Cliente não encontrado.');
    final client = _clients[index];
    _clients[index] = Cliente(
      id: client.id,
      nome: client.nome,
      email: client.email,
      cnpj: client.cnpj,
      cidade: client.cidade,
      telefone: client.telefone,
      vendasBloqueadas: bloqueado,
    );
  }

  @override
  Future<void> salvarProduto(Map<String, dynamic> dados) async {
    final nextId =
        _products.fold<int>(0, (max, p) => p.id > max ? p.id : max) + 1;
    _products.add(
      Produto(
        id: nextId,
        codigo: '$nextId',
        nome: dados['nome'] as String,
        descricao: dados['descricao'] as String? ?? '',
        imagem: dados['imagem'] as String? ?? '',
        ativo: dados['ativo'] as bool? ?? true,
        precos: const [],
      ),
    );
    final now = DateTime.now();
    _notifications.add(NotificacaoPedido(
      id: _notifications.length + 1,
      pedidoId: 0,
      status: 'NOVO_PRODUTO',
      data: now,
      titulo: 'Novo produto disponível',
      mensagem: '${dados['nome']} foi adicionado ao catálogo.',
    ));
  }

  @override
  Future<void> atualizarProduto(
    int produtoId,
    Map<String, dynamic> dados,
  ) async {
    final index = _products.indexWhere((produto) => produto.id == produtoId);
    if (index < 0) return;
    final produto = _products[index];
    _products[index] = Produto(
      id: produto.id,
      codigo: produto.codigo,
      nome: dados['nome'] as String,
      descricao: dados['descricao'] as String? ?? '',
      imagem: dados['imagem'] as String? ?? produto.imagem,
      ativo: dados['ativo'] as bool? ?? produto.ativo,
      precos: produto.precos,
    );
  }

  @override
  Future<void> excluirProduto(int produtoId) async {
    _products.removeWhere((produto) => produto.id == produtoId);
    _priceHistory.remove(produtoId);
  }

  @override
  Future<void> salvarPrecosProduto(
    int produtoId,
    List<PrecoProduto> precos,
  ) async {
    final index = _products.indexWhere((produto) => produto.id == produtoId);
    if (index < 0) return;
    final produto = _products[index];
    final now = DateTime.now();
    final previous = _products[index]
        .precos
        .map((price) => PrecoProduto(
              id: price.id,
              unidade: price.unidade,
              precoCompra: price.precoCompra,
              precoVenda: price.precoVenda,
              dataInicio: price.dataInicio,
              dataFim: now,
            ))
        .toList();
    _priceHistory.putIfAbsent(produtoId, () => []).addAll(previous);
    final effectivePrices = precos
        .map((price) => PrecoProduto(
              id: price.id,
              unidade: price.unidade,
              precoCompra: price.precoCompra,
              precoVenda: price.precoVenda,
              dataInicio: price.dataInicio ?? now,
              dataFim: price.dataFim,
            ))
        .toList();
    _priceHistory.putIfAbsent(produtoId, () => []).addAll(effectivePrices);
    _products[index] = Produto(
      id: produto.id,
      codigo: produto.codigo,
      nome: produto.nome,
      descricao: produto.descricao,
      imagem: produto.imagem,
      ativo: produto.ativo,
      precos: List.unmodifiable(effectivePrices),
    );
    _notifications.add(NotificacaoPedido(
      id: _notifications.length + 1,
      pedidoId: 0,
      status: 'NOVA_TABELA_PRECOS',
      data: now,
      titulo: 'Novos preços disponíveis',
      mensagem: 'A tabela de preços de ${produto.nome} foi atualizada.',
    ));
  }

  @override
  Future<List<PrecoProduto>> listarHistoricoPrecos(int produtoId) async =>
      List.unmodifiable(_priceHistory[produtoId] ??
          _products.firstWhere((product) => product.id == produtoId).precos);

  @override
  Future<EnderecoEntrega> obterEnderecoEntrega() async => _address;

  @override
  Future<void> criarPedidoParaCliente(int clienteId, List<ItemCarrinho> itens,
      {EnderecoEntrega? endereco}) async {
    final clientBlocked = _clients.any(
      (client) => client.id == clienteId && client.vendasBloqueadas,
    );
    final overdue = _orders.any((order) =>
        order.clienteId == clienteId && order.status == 'PAGAMENTO_EM_ATRASO');
    if (clientBlocked || overdue) {
      throw StateError(clientBlocked
          ? 'Vendas bloqueadas pelo administrador.'
          : 'Venda bloqueada por pagamento em atraso.');
    }
    final nextId =
        _orders.fold<int>(0, (max, p) => p.id > max ? p.id : max) + 1;
    final now = DateTime.now();
    _orders.add(Pedido(
      id: nextId,
      clienteId: clienteId,
      dataPedido: now,
      status: 'REALIZADO',
      valorTotal: itens.fold<double>(0, (total, item) => total + item.total),
      itens: itens
          .map((item) => ItemPedido(
                nome: item.produto.nome,
                unidade: item.preco.unidade,
                quantidade: item.quantidade.toDouble(),
                valorUnitario: item.preco.precoVenda,
                valorTotal: item.total,
              ))
          .toList(),
    ));
    _notifications.add(NotificacaoPedido(
      id: _notifications.length + 1,
      pedidoId: nextId,
      status: 'REALIZADO',
      data: now,
      titulo: 'Pedido confirmado',
      mensagem: 'Seu pedido #$nextId foi recebido com sucesso.',
    ));
    final matchingClients = _clients.where((client) => client.id == clienteId);
    final clientName =
        matchingClients.isEmpty ? null : matchingClients.first.nome;
    _adminNotifications.add(NotificacaoPedido(
      id: _adminNotifications.length + 1,
      pedidoId: nextId,
      status: 'NOVO_PEDIDO',
      data: now,
      titulo: 'Novo pedido recebido',
      mensagem: '${clientName ?? 'Cliente'} fez o pedido #$nextId.',
    ));
  }

  @override
  Future<List<Pedido>> listarPedidosCliente() async =>
      listarPedidosDoCliente(2);

  @override
  Future<List<Pedido>> listarPedidosDoCliente(int clienteId) async =>
      _orders.where((pedido) => pedido.clienteId == clienteId).toList()
        ..sort((a, b) => b.dataPedido.compareTo(a.dataPedido));

  @override
  Future<List<NotificacaoPedido>> listarNotificacoes() async => _notifications
      .where((notice) =>
          notice.pedidoId == 0 ||
          _orders.any(
              (order) => order.id == notice.pedidoId && order.clienteId == 2))
      .toList()
    ..sort((a, b) => b.data.compareTo(a.data));

  @override
  Future<List<NotificacaoPedido>> listarNotificacoesAdmin() async =>
      List.unmodifiable(_adminNotifications.reversed);

  @override
  Future<BloqueioVenda> verificarBloqueioVenda() async {
    final clientBlocked = _clients.any(
      (client) => client.id == _profile.id && client.vendasBloqueadas,
    );
    final overdue = _orders.any((order) =>
        order.clienteId == _profile.id &&
        order.status == 'PAGAMENTO_EM_ATRASO');
    final blocked = clientBlocked || overdue;
    return BloqueioVenda(
      bloqueado: blocked,
      mensagem: clientBlocked
          ? 'As vendas para este cliente foram bloqueadas pelo administrador.'
          : overdue
              ? 'Existem pagamentos em atraso. Novas compras estão bloqueadas até a regularização.'
              : '',
    );
  }

  @override
  Future<void> atualizarStatusPedido(int pedidoId, String status) async {
    final index = _orders.indexWhere((pedido) => pedido.id == pedidoId);
    if (index < 0) throw StateError('Pedido não encontrado.');
    if (_orders[index].status == status) return;
    _orders[index] = _orders[index].withStatus(status);
    _notifications.add(NotificacaoPedido(
      id: _notifications.length + 1,
      pedidoId: pedidoId,
      status: status,
      data: DateTime.now(),
      titulo: 'Pedido atualizado',
      mensagem:
          'O pedido #$pedidoId agora está como ${status.replaceAll('_', ' ').toLowerCase()}.',
    ));
  }

  @override
  Future<void> logout() async {}
}

class AppController {
  AppController() : repository = demoMode ? DemoRepository() : ApiRepository();

  final HortiRepository repository;
  Usuario? usuario;
  BloqueioVenda bloqueioVenda =
      const BloqueioVenda(bloqueado: false, mensagem: '');
  final List<ItemCarrinho> carrinho = [];

  double get totalCarrinho =>
      carrinho.fold(0, (total, item) => total + item.total);

  Future<Usuario> login(String email, String senha) async =>
      usuario = await repository.login(email, senha);
  Future<Usuario> loginGoogle() async =>
      usuario = await repository.loginGoogle();

  Future<PerfilCliente> obterPerfilCliente() => repository.obterPerfilCliente();

  Future<PerfilCliente> atualizarPerfilCliente(
    Map<String, dynamic> dados,
  ) async {
    final updated = await repository.atualizarPerfilCliente(dados);
    final current = usuario;
    if (current != null) {
      usuario = Usuario(
        id: current.id,
        nome: current.nome,
        email: updated.email,
        perfil: current.perfil,
        ativo: current.ativo,
      );
    }
    return updated;
  }

  Future<Usuario> obterPerfilAdministrador() =>
      repository.obterPerfilAdministrador();

  Future<Usuario> atualizarPerfilAdministrador(
    Map<String, dynamic> dados,
  ) async {
    final updated = await repository.atualizarPerfilAdministrador(dados);
    usuario = updated;
    return updated;
  }

  Future<BloqueioVenda> carregarBloqueioVenda() async =>
      bloqueioVenda = await repository.verificarBloqueioVenda();

  void updateCart(Produto produto, PrecoProduto preco, int delta) {
    final index = carrinho.indexWhere(
      (item) => item.produto.id == produto.id && item.preco.id == preco.id,
    );
    if (index < 0 && delta > 0) {
      carrinho.add(ItemCarrinho(produto: produto, preco: preco));
    } else if (index >= 0) {
      carrinho[index].quantidade += delta;
      if (carrinho[index].quantidade <= 0) carrinho.removeAt(index);
    }
  }

  int quantity(Produto produto, PrecoProduto preco) => carrinho
      .where(
        (item) => item.produto.id == produto.id && item.preco.id == preco.id,
      )
      .fold(0, (_, item) => item.quantidade);

  Future<void> logout() async {
    await repository.logout();
    usuario = null;
    bloqueioVenda = const BloqueioVenda(bloqueado: false, mensagem: '');
    carrinho.clear();
  }
}
