package br.edu.horti.order;

import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotEmpty;
import java.math.BigDecimal;
import java.sql.PreparedStatement;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.security.core.Authentication;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/pedidos")
public class PedidoController {
    private final JdbcTemplate jdbc;
    private final PedidoConsulta consulta;

    public PedidoController(JdbcTemplate jdbc, PedidoConsulta consulta) {
        this.jdbc = jdbc;
        this.consulta = consulta;
    }

    public record ItemRequest(long produtoId, long precoProdutoId,
                              @DecimalMin("0.001") BigDecimal quantidade) {}
    public record EnderecoRequest(String rua, String numero, String complemento,
                                  String bairro, String cidade, String cep) {}
    public record PedidoRequest(Long clienteId, @NotEmpty List<@Valid ItemRequest> itens,
                                EnderecoRequest endereco) {}

    @PostMapping
    @Transactional
    public Map<String, Object> criar(Authentication auth, @Valid @RequestBody PedidoRequest request) {
        boolean admin = auth.getAuthorities().stream()
                .anyMatch(authority -> "ROLE_ADMINISTRADOR".equals(authority.getAuthority()));
        List<Long> clientIds;
        if (admin) {
            if (request.clienteId() == null) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Selecione um cliente.");
            }
            clientIds = jdbc.queryForList("SELECT id FROM cliente WHERE id=?", Long.class, request.clienteId());
        } else {
            clientIds = jdbc.queryForList("""
                    SELECT c.id FROM cliente c JOIN usuario u ON u.id=c.usuario_id
                    WHERE lower(u.email)=lower(?) AND u.ativo=TRUE
                    """, Long.class, auth.getName());
        }
        if (clientIds.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Cliente não encontrado.");
        }
        long clientId = clientIds.get(0);
        Boolean manuallyBlocked = jdbc.queryForObject(
                "SELECT vendas_bloqueadas FROM cliente WHERE id=?",
                Boolean.class, clientId);
        if (Boolean.TRUE.equals(manuallyBlocked)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN,
                    "Vendas bloqueadas pelo administrador.");
        }
        Long overdue = jdbc.queryForObject(
                "SELECT COUNT(*) FROM pedido WHERE cliente_id=? AND status='PAGAMENTO_EM_ATRASO'",
                Long.class, clientId);
        if (overdue != null && overdue > 0) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN,
                    "Venda bloqueada por pagamento em atraso.");
        }

        EnderecoRequest delivery = request.endereco();
        if (delivery == null) {
            delivery = jdbc.queryForObject("""
                    SELECT rua,numero,'' AS complemento,bairro,cidade,cep FROM cliente WHERE id=?
                    """, (rs, row) -> new EnderecoRequest(
                    rs.getString("rua"), rs.getString("numero"), rs.getString("complemento"),
                    rs.getString("bairro"), rs.getString("cidade"), rs.getString("cep")), clientId);
        }

        record Calculated(long productId, long priceId, BigDecimal quantity,
                          BigDecimal unit, BigDecimal total) {}
        var calculated = new ArrayList<Calculated>();
        var orderTotal = BigDecimal.ZERO;
        for (var item : request.itens()) {
            var prices = jdbc.queryForList("""
                    SELECT preco_venda FROM preco_produto
                    WHERE id=? AND produto_id=? AND data_inicio<=CURRENT_TIMESTAMP
                      AND (data_fim IS NULL OR data_fim>CURRENT_TIMESTAMP)
                      AND EXISTS (SELECT 1 FROM produto WHERE id=? AND ativo=TRUE)
                    """, BigDecimal.class, item.precoProdutoId(), item.produtoId(), item.produtoId());
            if (prices.isEmpty()) {
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                        "Preço do produto não está disponível.");
            }
            var total = prices.get(0).multiply(item.quantidade());
            orderTotal = orderTotal.add(total);
            calculated.add(new Calculated(item.produtoId(), item.precoProdutoId(),
                    item.quantidade(), prices.get(0), total));
        }

        var finalTotal = orderTotal;
        var finalDelivery = delivery;
        var key = new GeneratedKeyHolder();
        jdbc.update(connection -> {
            PreparedStatement statement = connection.prepareStatement("""
                    INSERT INTO pedido(cliente_id,status,valor_total,entrega_rua,entrega_numero,
                                       entrega_complemento,entrega_bairro,entrega_cidade,entrega_cep)
                    VALUES (?,'REALIZADO',?,?,?,?,?,?,?)
                    """, new String[] {"id"});
            statement.setLong(1, clientId);
            statement.setBigDecimal(2, finalTotal);
            statement.setString(3, finalDelivery.rua());
            statement.setString(4, finalDelivery.numero());
            statement.setString(5, finalDelivery.complemento());
            statement.setString(6, finalDelivery.bairro());
            statement.setString(7, finalDelivery.cidade());
            statement.setString(8, finalDelivery.cep());
            return statement;
        }, key);
        long orderId = key.getKey().longValue();
        for (var item : calculated) {
            jdbc.update("""
                    INSERT INTO item_pedido(pedido_id,produto_id,preco_produto_id,quantidade,valor_unitario,valor_total)
                    VALUES (?,?,?,?,?,?)
                    """, orderId, item.productId(), item.priceId(), item.quantity(), item.unit(), item.total());
        }
        jdbc.update("INSERT INTO pedido_status_evento(pedido_id,status) VALUES (?,'REALIZADO')", orderId);
        jdbc.update("""
                INSERT INTO notificacao(usuario_id,perfil_destino,pedido_id,titulo,mensagem,tipo)
                SELECT u.id,'CLIENTE',?,'Pedido confirmado',?,'NOVO_PEDIDO'
                FROM cliente c JOIN usuario u ON u.id=c.usuario_id WHERE c.id=?
                """, orderId, "Seu pedido #" + orderId + " foi recebido com sucesso.", clientId);
        String clientName = jdbc.queryForObject("SELECT nome FROM cliente WHERE id=?", String.class, clientId);
        jdbc.update("""
                INSERT INTO notificacao(usuario_id,perfil_destino,pedido_id,titulo,mensagem,tipo)
                SELECT u.id,'ADMINISTRADOR',?,'Novo pedido recebido',?,'NOVO_PEDIDO'
                FROM usuario u WHERE u.perfil='ADMINISTRADOR' AND u.ativo=TRUE
                """, orderId, clientName + " fez o pedido #" + orderId + ".");
        return Map.of("id", orderId, "valorTotal", orderTotal, "status", "REALIZADO");
    }

    @GetMapping
    public List<Map<String, Object>> listar(Authentication auth) {
        return consulta.listarPorEmail(auth.getName());
    }

    @GetMapping("/notificacoes")
    public List<Map<String, Object>> notificacoes(Authentication auth) {
        return jdbc.queryForList("""
                SELECT n.id,COALESCE(n.pedido_id,0) AS "pedidoId",n.tipo AS status,
                       n.titulo,n.mensagem,n.criado_em AS data
                FROM notificacao n JOIN usuario u ON u.id=n.usuario_id
                WHERE lower(u.email)=lower(?) ORDER BY n.criado_em DESC,n.id DESC
                """, auth.getName());
    }

    @GetMapping("/endereco")
    public Map<String, Object> endereco(Authentication auth) {
        return jdbc.queryForMap("""
                SELECT c.rua,c.numero,'' AS complemento,c.bairro,c.cidade,c.cep
                FROM cliente c JOIN usuario u ON u.id=c.usuario_id
                WHERE lower(u.email)=lower(?)
                """, auth.getName());
    }

    @GetMapping("/bloqueio")
    public Map<String, Object> bloqueio(Authentication auth) {
        var result = jdbc.queryForList("""
                SELECT c.vendas_bloqueadas AS "manual",
                       EXISTS (SELECT 1 FROM pedido p
                               WHERE p.cliente_id=c.id
                                 AND p.status='PAGAMENTO_EM_ATRASO') AS "atraso"
                FROM cliente c JOIN usuario u ON u.id=c.usuario_id
                WHERE lower(u.email)=lower(?)
                """, auth.getName());
        boolean manual = !result.isEmpty() && Boolean.TRUE.equals(result.get(0).get("manual"));
        boolean overdue = !result.isEmpty() && Boolean.TRUE.equals(result.get(0).get("atraso"));
        boolean blocked = manual || overdue;
        return Map.of(
                "bloqueado", blocked,
                "mensagem", manual
                        ? "As vendas para este cliente foram bloqueadas pelo administrador."
                        : overdue
                                ? "Existem pagamentos em atraso. Novas compras estão bloqueadas até a regularização."
                                : "");
    }
}
