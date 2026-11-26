# Arquitetura do sistema

```mermaid
flowchart LR
    A[Aplicativo Flutter] -->|JSON / HTTPS| B[API REST Spring Boot]
    B --> C[(PostgreSQL)]
    B --> D[Validação Google]
    E[Administrador] --> A
    F[Cliente] --> A
```

## Fluxo do cadastro

```mermaid
sequenceDiagram
    participant Cliente
    participant App
    participant API
    participant Admin
    Cliente->>App: Preenche CNPJ e dados de entrega
    App->>API: POST /api/auth/cadastro
    API-->>App: Cadastro aguardando aprovação
    Admin->>API: PATCH /api/admin/usuarios/{id}/aprovar
    Cliente->>API: POST /api/auth/login
    API-->>Cliente: Token JWT e acesso liberado
```

## Regras adotadas

- Novos clientes são criados com `ativo = false`.
- Apenas administradores podem aprovar clientes e cadastrar produtos.
- Um produto pode possuir vários preços ativos, um para cada unidade de venda.
- O item do pedido preserva o valor unitário utilizado na compra.
- Senhas são armazenadas com BCrypt; nunca em texto puro.
- O token de acesso expira após 12 horas.
- O modo demonstração do Flutter não grava dados no PostgreSQL.

## Endpoints principais

| Método | Endpoint | Perfil |
|---|---|---|
| POST | `/api/auth/cadastro` | Público |
| POST | `/api/auth/login` | Público |
| POST | `/api/auth/google` | Público |
| GET | `/api/produtos` | Autenticado |
| POST | `/api/produtos` | Administrador |
| GET | `/api/admin/usuarios/pendentes` | Administrador |
| PATCH | `/api/admin/usuarios/{id}/aprovar` | Administrador |
| POST | `/api/pedidos` | Cliente |
| GET | `/api/pedidos` | Cliente |
| GET | `/api/admin/dashboard` | Administrador |
| GET | `/api/relatorios/produtos` | Administrador |
| GET | `/api/relatorios/pedidos/{id}` | Administrador |
