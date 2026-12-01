CREATE TABLE IF NOT EXISTS usuario (
  id BIGSERIAL PRIMARY KEY,
  nome VARCHAR(160) NOT NULL,
  email VARCHAR(180) NOT NULL UNIQUE,
  senha VARCHAR(255),
  perfil VARCHAR(20) NOT NULL CHECK (perfil IN ('ADMINISTRADOR', 'CLIENTE')),
  ativo BOOLEAN NOT NULL DEFAULT FALSE,
  provedor_login VARCHAR(20) NOT NULL DEFAULT 'LOCAL',
  criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS cliente (
  id BIGSERIAL PRIMARY KEY,
  usuario_id BIGINT NOT NULL UNIQUE REFERENCES usuario(id) ON DELETE CASCADE,
  nome VARCHAR(180) NOT NULL,
  cnpj VARCHAR(18) NOT NULL UNIQUE,
  telefone VARCHAR(30) NOT NULL,
  rua VARCHAR(180) NOT NULL,
  numero VARCHAR(20) NOT NULL,
  bairro VARCHAR(100) NOT NULL,
  cidade VARCHAR(100) NOT NULL,
  cep VARCHAR(10) NOT NULL,
  vendas_bloqueadas BOOLEAN NOT NULL DEFAULT FALSE
);
ALTER TABLE cliente ADD COLUMN IF NOT EXISTS vendas_bloqueadas BOOLEAN NOT NULL DEFAULT FALSE;

CREATE TABLE IF NOT EXISTS produto (
  id BIGSERIAL PRIMARY KEY,
  nome VARCHAR(140) NOT NULL UNIQUE,
  descricao TEXT,
  ativo BOOLEAN NOT NULL DEFAULT TRUE,
  criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS preco_produto (
  id BIGSERIAL PRIMARY KEY,
  produto_id BIGINT NOT NULL REFERENCES produto(id) ON DELETE CASCADE,
  unidade VARCHAR(20) NOT NULL CHECK (unidade IN ('UNIDADE', 'CAIXA', 'MEIA_CAIXA', 'KG', 'DEZ_KG')),
  preco_compra NUMERIC(12,2) NOT NULL CHECK (preco_compra >= 0),
  preco_venda NUMERIC(12,2) NOT NULL CHECK (preco_venda >= 0),
  data_inicio TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  data_fim TIMESTAMPTZ,
  notificado_em TIMESTAMPTZ,
  UNIQUE (produto_id, unidade, data_inicio)
);
ALTER TABLE preco_produto ADD COLUMN IF NOT EXISTS notificado_em TIMESTAMPTZ;
UPDATE preco_produto
SET notificado_em = data_inicio
WHERE data_inicio < CURRENT_TIMESTAMP AND notificado_em IS NULL;

CREATE TABLE IF NOT EXISTS pedido (
  id BIGSERIAL PRIMARY KEY,
  cliente_id BIGINT NOT NULL REFERENCES cliente(id),
  data_pedido TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status VARCHAR(25) NOT NULL DEFAULT 'REALIZADO' CHECK (status IN ('REALIZADO', 'EM_SEPARACAO', 'ENVIADO', 'ENTREGUE', 'CANCELADO', 'PAGO', 'PAGAMENTO_EM_ATRASO')),
  valor_total NUMERIC(12,2) NOT NULL DEFAULT 0,
  entrega_rua VARCHAR(180),
  entrega_numero VARCHAR(20),
  entrega_complemento VARCHAR(100),
  entrega_bairro VARCHAR(100),
  entrega_cidade VARCHAR(100),
  entrega_cep VARCHAR(10),
  entregue_em TIMESTAMPTZ
);

ALTER TABLE pedido DROP CONSTRAINT IF EXISTS pedido_status_check;
ALTER TABLE pedido ADD CONSTRAINT pedido_status_check
  CHECK (status IN ('REALIZADO', 'EM_SEPARACAO', 'ENVIADO', 'ENTREGUE', 'CANCELADO', 'PAGO', 'PAGAMENTO_EM_ATRASO'));
ALTER TABLE pedido ADD COLUMN IF NOT EXISTS entrega_rua VARCHAR(180);
ALTER TABLE pedido ADD COLUMN IF NOT EXISTS entrega_numero VARCHAR(20);
ALTER TABLE pedido ADD COLUMN IF NOT EXISTS entrega_complemento VARCHAR(100);
ALTER TABLE pedido ADD COLUMN IF NOT EXISTS entrega_bairro VARCHAR(100);
ALTER TABLE pedido ADD COLUMN IF NOT EXISTS entrega_cidade VARCHAR(100);
ALTER TABLE pedido ADD COLUMN IF NOT EXISTS entrega_cep VARCHAR(10);
ALTER TABLE pedido ADD COLUMN IF NOT EXISTS entregue_em TIMESTAMPTZ;

CREATE TABLE IF NOT EXISTS item_pedido (
  id BIGSERIAL PRIMARY KEY,
  pedido_id BIGINT NOT NULL REFERENCES pedido(id) ON DELETE CASCADE,
  produto_id BIGINT NOT NULL REFERENCES produto(id),
  preco_produto_id BIGINT NOT NULL REFERENCES preco_produto(id),
  quantidade NUMERIC(12,3) NOT NULL CHECK (quantidade > 0),
  valor_unitario NUMERIC(12,2) NOT NULL CHECK (valor_unitario >= 0),
  valor_total NUMERIC(12,2) NOT NULL CHECK (valor_total >= 0)
);

CREATE TABLE IF NOT EXISTS pedido_status_evento (
  id BIGSERIAL PRIMARY KEY,
  pedido_id BIGINT NOT NULL REFERENCES pedido(id) ON DELETE CASCADE,
  status VARCHAR(25) NOT NULL CHECK (status IN ('REALIZADO', 'EM_SEPARACAO', 'ENVIADO', 'ENTREGUE', 'CANCELADO', 'PAGO', 'PAGAMENTO_EM_ATRASO')),
  criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE pedido_status_evento DROP CONSTRAINT IF EXISTS pedido_status_evento_status_check;
ALTER TABLE pedido_status_evento ADD CONSTRAINT pedido_status_evento_status_check
  CHECK (status IN ('REALIZADO', 'EM_SEPARACAO', 'ENVIADO', 'ENTREGUE', 'CANCELADO', 'PAGO', 'PAGAMENTO_EM_ATRASO'));

CREATE TABLE IF NOT EXISTS notificacao (
  id BIGSERIAL PRIMARY KEY,
  usuario_id BIGINT REFERENCES usuario(id) ON DELETE CASCADE,
  perfil_destino VARCHAR(20) CHECK (perfil_destino IN ('ADMINISTRADOR', 'CLIENTE')),
  pedido_id BIGINT REFERENCES pedido(id) ON DELETE CASCADE,
  titulo VARCHAR(160) NOT NULL,
  mensagem TEXT NOT NULL,
  tipo VARCHAR(40) NOT NULL,
  criado_em TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO pedido_status_evento(pedido_id,status,criado_em)
SELECT p.id,p.status,p.data_pedido FROM pedido p
WHERE NOT EXISTS (SELECT 1 FROM pedido_status_evento e WHERE e.pedido_id=p.id);

CREATE INDEX IF NOT EXISTS idx_usuario_email ON usuario(email);
CREATE INDEX IF NOT EXISTS idx_usuario_aprovacao ON usuario(ativo, perfil);
CREATE INDEX IF NOT EXISTS idx_preco_produto_atual ON preco_produto(produto_id, data_fim);
CREATE INDEX IF NOT EXISTS idx_pedido_cliente_data ON pedido(cliente_id, data_pedido DESC);
CREATE INDEX IF NOT EXISTS idx_item_pedido_pedido ON item_pedido(pedido_id);
CREATE INDEX IF NOT EXISTS idx_pedido_status_evento_pedido ON pedido_status_evento(pedido_id, criado_em DESC);
CREATE INDEX IF NOT EXISTS idx_notificacao_usuario ON notificacao(usuario_id, criado_em DESC);
CREATE INDEX IF NOT EXISTS idx_notificacao_perfil ON notificacao(perfil_destino, criado_em DESC);
