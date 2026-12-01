# Manual do usuário — Pedido de Hortifrúti

**Versão:** 1.0
**Atualizado em:** 01/12/2026

## Sumário

1. [Apresentação](#1-apresentação)
2. [Acesso ao aplicativo](#2-acesso-ao-aplicativo)
3. [Área do cliente](#3-área-do-cliente)
4. [Área do administrador](#4-área-do-administrador)
5. [Solução de problemas](#5-solução-de-problemas)
6. [Instalação e configuração técnica](#6-instalação-e-configuração-técnica)

## 1. Apresentação

O Pedido de Hortifrúti conecta clientes a um catálogo de produtos e permite que façam pedidos pelo aplicativo. O administrador mantém produtos e preços, acompanha pedidos, gerencia cadastros e publica avisos.

O aplicativo tem duas áreas, determinadas pela conta usada no acesso:

- **Cliente:** Produtos, Carrinho, Pedidos, Avisos e Perfil.
- **Administrador:** Início, Produtos, Preços, Histórico e Perfil.

Os nomes podem variar ligeiramente conforme a versão instalada.

## 2. Acesso ao aplicativo

### 2.1 Entrar

1. Abra o aplicativo.
2. Informe seu e-mail e senha e toque em **Entrar**. Também é possível usar **Continuar com o Google**, se essa opção tiver sido configurada.
3. No modo demonstração, a conta `admin@horti.com` abre a área administrativa. Use uma senha com pelo menos seis caracteres; `admin123` é o exemplo disponível.
4. Para experimentar a área do cliente no modo demonstração, use outro e-mail e uma senha com pelo menos seis caracteres. A tela de acesso já sugere `cliente@horti.com`.

Na instalação conectada ao servidor, use as credenciais fornecidas pela organização. Cadastros novos de clientes podem precisar da aprovação do administrador antes do primeiro acesso.

![Tela de acesso ao aplicativo](docs/manual-screenshots/login.png)
*Figura 1 — Acesso ao aplicativo com e-mail e senha.*

### 2.2 Criar cadastro de cliente

1. Na tela de acesso, toque em **Criar cadastro de cliente**.
2. Preencha os dados solicitados, incluindo dados da empresa, contato e endereço.
3. Envie o cadastro. Se a aprovação estiver habilitada, aguarde a liberação do administrador para entrar.

## 3. Área do cliente

### 3.1 Consultar produtos

1. Abra **Produtos**.
2. Pesquise pelo nome ou código para localizar um item.
3. Escolha uma unidade disponível e informe a quantidade desejada.
4. Produtos temporariamente indisponíveis não aparecem no catálogo.

![Catálogo de produtos do cliente](docs/manual-screenshots/cliente-produtos.png)
*Figura 2 — Catálogo de produtos disponível para o cliente.*

### 3.2 Revisar o carrinho e enviar um pedido

1. Abra **Carrinho** para revisar os itens e quantidades.
2. Toque em **Finalizar pedido**.
3. Confira ou altere o endereço de entrega e toque em **Confirmar endereço**.
4. Aguarde a confirmação de que o pedido foi criado.

Se as compras estiverem bloqueadas para a conta, o aplicativo informa o bloqueio e não permite enviar o pedido. Entre em contato com o administrador da loja para verificar a situação.

### 3.3 Acompanhar pedidos e avisos

- Em **Pedidos**, consulte os pedidos enviados e seus estados.
- Em **Avisos**, leia as notificações recebidas.

![Tela de pedidos do cliente](docs/manual-screenshots/cliente-pedidos.png)
*Figura 3 — Acompanhamento dos pedidos enviados.*

![Tela de avisos do cliente](docs/manual-screenshots/cliente-avisos.png)
*Figura 4 — Avisos e notificações recebidos.*

### 3.4 Alterar o cadastro

1. Abra **Perfil** e toque no cartão com o nome e e-mail da empresa.
2. Altere os dados disponíveis, como contato e endereço.
3. Para trocar a senha, preencha a senha nova e a confirmação; deixe esses campos vazios para manter a senha atual.
4. Salve as alterações.

Razão social e CNPJ não podem ser alterados nessa tela.

![Perfil do cliente](docs/manual-screenshots/cliente-perfil.png)
*Figura 5 — Perfil do cliente e acesso à edição do cadastro.*

![Edição do cadastro do cliente](docs/manual-screenshots/cliente-editar-cadastro.png)
*Figura 6 — Dados editáveis do cadastro do cliente.*

## 4. Área do administrador

### 4.1 Aprovar cadastros

Na tela **Início**, consulte os cadastros pendentes e aprove os clientes que podem acessar a loja. Após a aprovação, o cliente poderá entrar com a conta cadastrada.

![Início da área administrativa](docs/manual-screenshots/admin-inicio.png)
*Figura 7 — Painel inicial do administrador.*

### 4.2 Cadastrar e editar produtos

1. Abra **Produtos** e toque em **Novo produto** para cadastrar um item, ou toque em um produto existente para editá-lo.
2. Selecione uma imagem, informe nome e descrição e salve.
3. O código do produto é gerado pelo sistema.
4. Em um produto existente, use **Produto disponível para venda** para ativar ou inativar o item. Ao inativar por falta temporária de estoque, ele deixa de aparecer para clientes e pode ser reativado depois.
5. **Excluir produto** remove o item após confirmação. Se já houver pedidos associados, a exclusão é impedida para preservar o histórico; inative o produto nesse caso.

![Lista de produtos do administrador](docs/manual-screenshots/admin-produtos.png)
*Figura 8 — Produtos cadastrados na área administrativa.*

### 4.3 Configurar preços e unidades

1. Abra **Preços** e pesquise pelo nome ou código.
2. Selecione o produto para abrir **Alterar preços**.
3. Informe unidade, preço de compra e preço de venda. Use **Adicionar unidade e preço** quando o produto for vendido em mais de uma unidade.
4. Use **Disponível para venda** para ativar ou inativar temporariamente o produto, por exemplo quando estiver sem estoque. O status vale para o catálogo inteiro, mesmo que seja alterado nesta tela.
5. Toque em **Salvar preços** para gravar as alterações.

Produtos novos aparecem na lista de preços mesmo antes de receberem o primeiro preço, para que o administrador possa configurá-los.

![Lista de preços dos produtos](docs/manual-screenshots/admin-precos.png)
*Figura 9 — Lista de produtos para consulta e configuração de preços.*

![Edição de preços e disponibilidade](docs/manual-screenshots/admin-alterar-precos.png)
*Figura 10 — Preços, unidades e disponibilidade temporária do produto.*

### 4.4 Gerenciar clientes

1. Abra **Perfil** e selecione **Gerenciar clientes**.
2. Escolha um cliente para editar dados básicos do cadastro.
3. Use **Bloquear vendas** para impedir que aquele cliente envie novos pedidos; desative a opção para liberar as compras novamente.

O bloqueio se aplica ao cliente selecionado e não exclui os pedidos já registrados.

![Perfil do administrador](docs/manual-screenshots/admin-perfil.png)
*Figura 11 — Perfil e opções de administração.*

![Gerenciamento dos clientes](docs/manual-screenshots/admin-clientes.png)
*Figura 12 — Cadastro dos clientes e controle de bloqueio de vendas.*

### 4.5 Histórico, pedidos e notificações

- Em **Histórico**, consulte pedidos e atualize seus estados conforme o andamento da venda.
- Em **Perfil**, abra **Notificações** para consultar avisos de pedidos e do sistema.
- O cartão do administrador em **Perfil** permite atualizar os dados de acesso. A senha nova é opcional.

## 5. Solução de problemas

| Situação | O que fazer |
| --- | --- |
| Não consigo entrar | Confira e-mail e senha. No servidor real, confirme se o cadastro foi aprovado e está ativo. |
| Não encontro um produto | Limpe ou ajuste a pesquisa. O catálogo do cliente mostra somente produtos ativos. |
| Produto sem estoque | O administrador pode desativar **Disponível para venda** e reativar o produto quando houver estoque. |
| Não consigo excluir um produto | Se o produto estiver em pedidos existentes, ele precisa ser inativado em vez de excluído. |
| Não consigo finalizar a compra | Consulte o aviso de bloqueio exibido no carrinho e contate a loja. |
| Lista não carrega ou ocorre erro de conexão | Confirme a conexão com a internet e, na instalação de servidor, verifique se a API está disponível. Tente novamente. |
| Login Google não funciona | Esse acesso exige configuração das credenciais Android e Google no ambiente da instalação. Use e-mail e senha enquanto isso. |

## 6. Instalação e configuração técnica

Esta seção é destinada a quem prepara o aplicativo para avaliação ou instalação. Para configurar Flutter, Android Studio, API e PostgreSQL, consulte [SETUP.md](SETUP.md). A visão de componentes e endpoints está em [docs/arquitetura.md](docs/arquitetura.md).

### 6.1 Instalar no celular Android

Baixe a versão Android arm64 do aplicativo:

[**Baixar APK do Pedido de Hortifrúti**](docs/downloads/Pedido-de-Hortifruti-Android-arm64.apk)

Para instalar no celular:

1. Abra o link acima no celular e baixe o arquivo APK. Se estiver lendo este manual no computador, transfira o APK para o celular por USB ou outro meio de sua preferência.
2. Abra o arquivo baixado pela notificação de download ou pelo aplicativo **Arquivos** (pasta **Downloads**).
3. Se o Android solicitar, permita que o navegador ou o aplicativo Arquivos instale aplicativos dessa fonte. Essa autorização pode ser revogada depois nas configurações do Android.
4. Toque em **Instalar** e, ao concluir, toque em **Abrir**.

O APK foi compilado para Android arm64 e instalado com sucesso em um Motorola Edge 20 com Android 13. Esta versão é uma build de demonstração: usa dados locais, não conecta à API e não envia pedidos para o servidor. Para as contas de demonstração, consulte [2.1 Entrar](#21-entrar).

### 6.2 Executar em demonstração

No terminal, dentro de `app_flutter`, execute:

```powershell
flutter pub get
flutter run --dart-define=DEMO_MODE=true
```

O modo demonstração usa dados locais de exemplo e não grava pedidos no servidor.

### 6.3 Conectar à API

Inicie PostgreSQL e a API conforme [SETUP.md](SETUP.md). No emulador Android, execute:

```powershell
flutter run --dart-define=DEMO_MODE=false --dart-define=API_URL=http://10.0.2.2:8080/api
```

Em um aparelho físico, troque `10.0.2.2` pelo endereço IP do computador na rede local. Proteja e substitua as credenciais e chaves padrão antes de disponibilizar o serviço fora do ambiente de desenvolvimento.
