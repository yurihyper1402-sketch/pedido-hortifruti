# Pedido de Hortifrúti — Projeto Integrador I

Projeto acadêmico separado em dois módulos:

- `app_flutter`: aplicativo Android em Flutter/Dart.
- `backend_java`: API REST em Java/Spring Boot com PostgreSQL.

## O que já está implementado

- splash animada inspirada na fluidez de aplicativos de delivery;
- login com e-mail/senha e botão do Google;
- cadastro completo do cliente com CNPJ e endereço;
- aprovação de novos clientes pelo administrador;
- catálogo pesquisável com unidades e controles de quantidade;
- carrinho e criação de pedidos;
- cadastro administrativo de produtos, unidades e preços;
- dashboard administrativo;
- API REST com autenticação JWT e controle de perfil;
- banco PostgreSQL com todas as entidades solicitadas;
- relatórios geral de produtos e individual por pedido na API.

## Execução rápida

Consulte [SETUP.md](SETUP.md). O aplicativo inicia em modo de demonstração por padrão, permitindo avaliar as telas antes da instalação do Java/PostgreSQL.

## Usuário demonstrativo

- Administrador: `admin@horti.com` / `admin123`
- Cliente: qualquer outro e-mail e senha com pelo menos 6 caracteres.

No backend real, altere imediatamente as credenciais administrativas por variáveis de ambiente.
