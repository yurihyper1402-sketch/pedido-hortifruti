package br.edu.horti.product;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import java.math.BigDecimal;
import java.sql.PreparedStatement;
import java.time.OffsetDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/produtos")
public class ProdutoController {
    private final JdbcTemplate jdbc;

    public ProdutoController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public record PrecoRequest(@NotBlank String unidade,
                               @DecimalMin("0.00") BigDecimal precoCompra,
                               @DecimalMin("0.00") BigDecimal precoVenda,
                               OffsetDateTime dataInicio,
                               OffsetDateTime dataFim) {}
    public record ProdutoRequest(@NotBlank String nome, String descricao, Boolean ativo,
                                 List<@Valid PrecoRequest> precos) {}
    public record PrecosRequest(List<@Valid PrecoRequest> precos) {}

    @GetMapping
    public List<Map<String, Object>> listar(Authentication auth) {
        boolean administrador = auth.getAuthorities().stream()
                .anyMatch(authority -> authority.getAuthority().equals("ROLE_ADMINISTRADOR"));
        return jdbc.query("""
                SELECT p.id,p.id::text AS codigo,p.nome,p.descricao,p.ativo,
                       pp.id AS preco_id,pp.unidade,pp.preco_compra,pp.preco_venda,
                       pp.data_inicio,pp.data_fim
                FROM produto p
                LEFT JOIN preco_produto pp ON pp.produto_id=p.id
                    AND pp.data_inicio<=CURRENT_TIMESTAMP
                    AND (pp.data_fim IS NULL OR pp.data_fim>CURRENT_TIMESTAMP)
                WHERE (?=TRUE OR p.ativo=TRUE)
                ORDER BY p.nome,pp.preco_venda,pp.id
                """, ps -> ps.setBoolean(1, administrador), rows -> {
            var products = new ArrayList<Map<String, Object>>();
            List<Map<String, Object>> prices = null;
            long currentProductId = 0;
            while (rows.next()) {
                long productId = rows.getLong("id");
                if (prices == null || currentProductId != productId) {
                    currentProductId = productId;
                    prices = new ArrayList<>();
                    var product = new LinkedHashMap<String, Object>();
                    product.put("id", productId);
                    product.put("codigo", rows.getString("codigo"));
                    product.put("nome", rows.getString("nome"));
                    product.put("descricao", rows.getString("descricao"));
                    product.put("ativo", rows.getBoolean("ativo"));
                    product.put("precos", prices);
                    products.add(product);
                }
                long priceId = rows.getLong("preco_id");
                if (!rows.wasNull()) {
                    var price = new LinkedHashMap<String, Object>();
                    price.put("id", priceId);
                    price.put("unidade", rows.getString("unidade"));
                    price.put("precoCompra", rows.getBigDecimal("preco_compra"));
                    price.put("precoVenda", rows.getBigDecimal("preco_venda"));
                    price.put("dataInicio", rows.getObject("data_inicio"));
                    price.put("dataFim", rows.getObject("data_fim"));
                    prices.add(price);
                }
            }
            return products;
        });
    }

    @PostMapping
    @Transactional
    public Map<String, Object> criar(@Valid @RequestBody ProdutoRequest request) {
        var key = new GeneratedKeyHolder();
        jdbc.update(connection -> {
            PreparedStatement statement = connection.prepareStatement(
                    "INSERT INTO produto(nome,descricao,ativo) VALUES (?,?,?)", new String[] {"id"});
            statement.setString(1, request.nome());
            statement.setString(2, request.descricao());
            statement.setBoolean(3, request.ativo() == null || request.ativo());
            return statement;
        }, key);
        var productId = key.getKey().longValue();
        for (var price : request.precos() == null ? List.<PrecoRequest>of() : request.precos()) {
            jdbc.update("""
                    INSERT INTO preco_produto(produto_id,unidade,preco_compra,preco_venda,data_inicio,data_fim)
                    VALUES (?,?,?,?,COALESCE(?,CURRENT_TIMESTAMP),?)
                    """, productId, price.unidade(), price.precoCompra(), price.precoVenda(),
                    price.dataInicio(), price.dataFim());
        }
        jdbc.update("""
                INSERT INTO notificacao(usuario_id,perfil_destino,titulo,mensagem,tipo)
                SELECT u.id,'CLIENTE','Novo produto disponível',?,'NOVO_PRODUTO'
                FROM usuario u WHERE u.perfil='CLIENTE' AND u.ativo=TRUE
                """, request.nome() + " foi adicionado ao catálogo.");
        return Map.of("id", productId, "codigo", String.valueOf(productId), "mensagem", "Produto cadastrado com sucesso.");
    }

    @PutMapping("/{id}")
    public Map<String, String> atualizar(@PathVariable long id, @Valid @RequestBody ProdutoRequest request) {
        var changed = jdbc.update("UPDATE produto SET nome=?,descricao=?,ativo=? WHERE id=?",
                request.nome(), request.descricao(), request.ativo() == null || request.ativo(), id);
        if (changed == 0) throw new org.springframework.web.server.ResponseStatusException(
                org.springframework.http.HttpStatus.NOT_FOUND, "Produto não encontrado.");
        return Map.of("mensagem", "Produto atualizado.");
    }

    @DeleteMapping("/{id}")
    @Transactional
    public Map<String, String> excluir(@PathVariable long id) {
        var exists = jdbc.queryForList("SELECT id FROM produto WHERE id=?", Long.class, id);
        if (exists.isEmpty()) throw new org.springframework.web.server.ResponseStatusException(
                HttpStatus.NOT_FOUND, "Produto não encontrado.");
        Integer orderItems = jdbc.queryForObject(
                "SELECT COUNT(*) FROM item_pedido WHERE produto_id=?", Integer.class, id);
        if (orderItems != null && orderItems > 0) {
            throw new org.springframework.web.server.ResponseStatusException(
                    HttpStatus.CONFLICT,
                    "Este produto consta em pedidos e não pode ser excluído. Inative-o para preservar o histórico.");
        }
        jdbc.update("DELETE FROM produto WHERE id=?", id);
        return Map.of("mensagem", "Produto excluído.");
    }

    @PutMapping("/{id}/precos")
    @Transactional
    public Map<String, String> atualizarPrecos(@PathVariable long id, @Valid @RequestBody PrecosRequest request) {
        var exists = jdbc.queryForList("SELECT id FROM produto WHERE id=?", Long.class, id);
        if (exists.isEmpty()) throw new org.springframework.web.server.ResponseStatusException(
                org.springframework.http.HttpStatus.NOT_FOUND, "Produto não encontrado.");
        jdbc.update("""
                UPDATE preco_produto SET data_fim=CURRENT_TIMESTAMP
                WHERE produto_id=? AND (data_fim IS NULL OR data_fim>CURRENT_TIMESTAMP)
                """, id);
        for (var price : request.precos() == null ? List.<PrecoRequest>of() : request.precos()) {
            jdbc.update("""
                    INSERT INTO preco_produto(produto_id,unidade,preco_compra,preco_venda,data_inicio,data_fim)
                    VALUES (?,?,?,?,COALESCE(?,CURRENT_TIMESTAMP),?)
                    """, id, price.unidade(), price.precoCompra(), price.precoVenda(),
                    price.dataInicio(), price.dataFim());
        }
        return Map.of("mensagem", "Preços atualizados.");
    }

    @GetMapping("/{id}/precos/historico")
    public List<Map<String, Object>> historicoPrecos(@PathVariable long id) {
        return jdbc.queryForList("""
                SELECT id,unidade,preco_compra AS "precoCompra",preco_venda AS "precoVenda",
                       data_inicio AS "dataInicio",data_fim AS "dataFim"
                FROM preco_produto WHERE produto_id=? ORDER BY data_inicio DESC,id DESC
                """, id);
    }
}
