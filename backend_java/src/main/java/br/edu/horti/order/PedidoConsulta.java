package br.edu.horti.order;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Repository;

@Repository
public class PedidoConsulta {
    private static final String HISTORICO = """
            SELECT p.id,p.cliente_id,p.data_pedido,p.status,p.valor_total,
                   i.id AS item_id,pr.nome,pp.unidade,i.quantidade,
                   i.valor_unitario,i.valor_total AS total_item
            FROM pedido p
            LEFT JOIN item_pedido i ON i.pedido_id=p.id
            LEFT JOIN produto pr ON pr.id=i.produto_id
            LEFT JOIN preco_produto pp ON pp.id=i.preco_produto_id
            WHERE %s
            ORDER BY p.data_pedido DESC,p.id DESC,pr.nome,i.id
            """;

    private final JdbcTemplate jdbc;

    public PedidoConsulta(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    public List<Map<String, Object>> listarPorCliente(long clienteId) {
        return listar("p.cliente_id=?", clienteId);
    }

    public List<Map<String, Object>> listarPorEmail(String email) {
        return listar("""
                p.cliente_id IN (
                    SELECT c.id FROM cliente c JOIN usuario u ON u.id=c.usuario_id
                    WHERE lower(u.email)=lower(?)
                )
                """, email);
    }

    private List<Map<String, Object>> listar(String filtro, Object parametro) {
        return jdbc.query(HISTORICO.formatted(filtro), rows -> {
            var orders = new ArrayList<Map<String, Object>>();
            List<Map<String, Object>> items = null;
            long currentOrderId = 0;
            while (rows.next()) {
                long orderId = rows.getLong("id");
                if (items == null || currentOrderId != orderId) {
                    currentOrderId = orderId;
                    items = new ArrayList<>();
                    orders.add(Map.of(
                            "id", orderId,
                            "clienteId", rows.getLong("cliente_id"),
                            "dataPedido", rows.getObject("data_pedido"),
                            "status", rows.getString("status"),
                            "valorTotal", rows.getBigDecimal("valor_total"),
                            "itens", items));
                }
                if (rows.getObject("item_id") != null) {
                    items.add(Map.of(
                            "nome", rows.getString("nome"),
                            "unidade", rows.getString("unidade"),
                            "quantidade", rows.getBigDecimal("quantidade"),
                            "valorUnitario", rows.getBigDecimal("valor_unitario"),
                            "valorTotal", rows.getBigDecimal("total_item")));
                }
            }
            return orders;
        }, parametro);
    }
}
