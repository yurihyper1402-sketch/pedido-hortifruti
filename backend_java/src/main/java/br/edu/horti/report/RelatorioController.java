package br.edu.horti.report;

import java.util.List;
import java.util.Map;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/relatorios")
public class RelatorioController {
    private final JdbcTemplate jdbc;

    public RelatorioController(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @GetMapping("/produtos")
    public List<Map<String, Object>> produtos() {
        return jdbc.queryForList("""
                SELECT pr.id,pr.nome,pp.unidade,SUM(i.quantidade) AS quantidade,
                       SUM(i.valor_total) AS "valorTotal"
                FROM item_pedido i JOIN pedido p ON p.id=i.pedido_id
                JOIN produto pr ON pr.id=i.produto_id JOIN preco_produto pp ON pp.id=i.preco_produto_id
                WHERE p.status<>'CANCELADO' GROUP BY pr.id,pr.nome,pp.unidade ORDER BY pr.nome,pp.unidade
                """);
    }

    @GetMapping("/pedidos/{pedidoId}")
    public Map<String, Object> pedido(@PathVariable long pedidoId) {
        var header = jdbc.queryForMap("""
                SELECT p.id,p.data_pedido AS "dataPedido",p.status,p.valor_total AS "valorTotal",
                       c.nome,c.cnpj,c.telefone,c.rua,c.numero,c.bairro,c.cidade,c.cep
                FROM pedido p JOIN cliente c ON c.id=p.cliente_id WHERE p.id=?
                """, pedidoId);
        header.put("itens", jdbc.queryForList("""
                SELECT pr.nome,pp.unidade,i.quantidade,i.valor_unitario AS "valorUnitario",i.valor_total AS "valorTotal"
                FROM item_pedido i JOIN produto pr ON pr.id=i.produto_id
                JOIN preco_produto pp ON pp.id=i.preco_produto_id WHERE i.pedido_id=? ORDER BY pr.nome
                """, pedidoId));
        return header;
    }
}
