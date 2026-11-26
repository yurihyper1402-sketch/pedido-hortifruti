INSERT INTO produto(nome,descricao,ativo)
SELECT seed.nome,seed.descricao,TRUE
FROM (VALUES
  ('Tomate Salada','Tomate fresco selecionado'),
  ('Tomate Italiano','Ideal para molhos'),
  ('Brócolis Ninja','Unidades frescas'),
  ('Cenoura Brasília','Cenoura selecionada'),
  ('Berinjela','Berinjela fresca'),
  ('Pimentão Vermelho','Pimentão selecionado')
) AS seed(nome,descricao)
WHERE NOT EXISTS (SELECT 1 FROM produto p WHERE p.nome=seed.nome);

INSERT INTO preco_produto(produto_id,unidade,preco_compra,preco_venda)
SELECT p.id,v.unidade,v.compra,v.venda
FROM produto p
JOIN (VALUES
  ('Tomate Salada','KG',4.20,6.50),
  ('Tomate Salada','CAIXA',70.00,89.90),
  ('Tomate Italiano','KG',4.80,7.20),
  ('Brócolis Ninja','UNIDADE',4.00,6.90),
  ('Cenoura Brasília','KG',3.20,5.40),
  ('Cenoura Brasília','DEZ_KG',29.00,48.00),
  ('Berinjela','KG',4.50,7.80),
  ('Pimentão Vermelho','KG',8.00,12.90),
  ('Pimentão Vermelho','MEIA_CAIXA',40.00,59.90)
) AS v(nome,unidade,compra,venda) ON v.nome=p.nome
WHERE NOT EXISTS (
  SELECT 1 FROM preco_produto pp
  WHERE pp.produto_id=p.id AND pp.unidade=v.unidade AND pp.data_fim IS NULL
);
