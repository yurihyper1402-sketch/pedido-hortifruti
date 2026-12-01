package br.edu.horti.admin;

import br.edu.horti.order.PedidoConsulta;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import java.math.BigDecimal;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/admin")
public class AdminController {
    private final JdbcTemplate jdbc;
    private final PedidoConsulta consulta;

    public AdminController(JdbcTemplate jdbc, PedidoConsulta consulta) {
        this.jdbc = jdbc;
        this.consulta = consulta;
    }

    public record StatusRequest(String status) {}
    public record ClienteUpdateRequest(
            @NotBlank String nome,
            @Email @NotBlank String email,
            @NotBlank String cnpj,
            @NotBlank String telefone,
            @NotBlank String cidade) {}
    public record BloqueioVendasRequest(boolean bloqueado) {}

    @GetMapping("/usuarios/clientes")
    public List<Map<String, Object>> clientes() {
        return jdbc.queryForList("""
                SELECT c.id,c.nome,u.email,c.cnpj,c.telefone,c.cidade,
                       c.vendas_bloqueadas AS "vendasBloqueadas"
                FROM cliente c JOIN usuario u ON u.id=c.usuario_id
                WHERE u.ativo=TRUE ORDER BY c.nome
                """);
    }

    @PutMapping("/usuarios/clientes/{id}")
    @Transactional
    public Map<String, String> atualizarCliente(
            @PathVariable long id,
            @Valid @RequestBody ClienteUpdateRequest request) {
        var userIds = jdbc.queryForList(
                "SELECT usuario_id FROM cliente WHERE id=?", Long.class, id);
        if (userIds.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Cliente não encontrado.");
        }
        var userId = userIds.get(0);
        var email = request.email().trim().toLowerCase(Locale.ROOT);
        var duplicateEmail = jdbc.queryForObject(
                "SELECT COUNT(*) FROM usuario WHERE lower(email)=lower(?) AND id<>?",
                Long.class, email, userId);
        if (duplicateEmail != null && duplicateEmail > 0) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "E-mail já cadastrado.");
        }
        var duplicateCnpj = jdbc.queryForObject(
                "SELECT COUNT(*) FROM cliente WHERE cnpj=? AND id<>?",
                Long.class, request.cnpj().trim(), id);
        if (duplicateCnpj != null && duplicateCnpj > 0) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "CNPJ já cadastrado.");
        }
        jdbc.update("UPDATE usuario SET nome=?,email=? WHERE id=?",
                request.nome().trim(), email, userId);
        jdbc.update("""
                UPDATE cliente SET nome=?,cnpj=?,telefone=?,cidade=? WHERE id=?
                """, request.nome().trim(), request.cnpj().trim(),
                request.telefone().trim(), request.cidade().trim(), id);
        return Map.of("mensagem", "Cadastro do cliente atualizado.");
    }

    @PatchMapping("/usuarios/clientes/{id}/bloqueio-vendas")
    public Map<String, Object> bloquearVendas(
            @PathVariable long id,
            @RequestBody BloqueioVendasRequest request) {
        var changed = jdbc.update(
                "UPDATE cliente SET vendas_bloqueadas=? WHERE id=?",
                request.bloqueado(), id);
        if (changed == 0) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Cliente não encontrado.");
        }
        return Map.of(
                "bloqueado", request.bloqueado(),
                "mensagem", request.bloqueado()
                        ? "Vendas bloqueadas para este cliente."
                        : "Vendas liberadas para este cliente.");
    }

    @GetMapping("/clientes/{id}/pedidos")
    public List<Map<String, Object>> pedidosDoCliente(@PathVariable long id) {
        return consulta.listarPorCliente(id);
    }

    @PatchMapping("/pedidos/{id}/status")
    @Transactional
    public Map<String, String> atualizarStatus(@PathVariable long id, @RequestBody StatusRequest request) {
        var allowed = List.of("REALIZADO", "EM_SEPARACAO", "ENVIADO", "ENTREGUE", "CANCELADO",
                "PAGO", "PAGAMENTO_EM_ATRASO");
        if (request.status() == null || !allowed.contains(request.status())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Status inválido.");
        }
        var current = jdbc.queryForList("SELECT status FROM pedido WHERE id=?", String.class, id);
        if (current.isEmpty()) throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Pedido não encontrado.");
        if (!current.get(0).equals(request.status())) {
            jdbc.update("""
                    UPDATE pedido SET status=?,
                    entregue_em=CASE WHEN ?='ENTREGUE' THEN COALESCE(entregue_em,CURRENT_TIMESTAMP) ELSE entregue_em END
                    WHERE id=?
                    """, request.status(), request.status(), id);
            jdbc.update("INSERT INTO pedido_status_evento(pedido_id,status) VALUES (?,?)", id, request.status());
            jdbc.update("""
                    INSERT INTO notificacao(usuario_id,perfil_destino,pedido_id,titulo,mensagem,tipo)
                    SELECT u.id,'CLIENTE',p.id,'Pedido atualizado',?,'STATUS_PEDIDO'
                    FROM pedido p JOIN cliente c ON c.id=p.cliente_id JOIN usuario u ON u.id=c.usuario_id
                    WHERE p.id=?
                    """, "O pedido #" + id + " foi atualizado para " + request.status().replace('_', ' ') + ".", id);
        }
        return Map.of("mensagem", "Status atualizado.");
    }

    @GetMapping("/usuarios/pendentes")
    public List<Map<String, Object>> pendentes() {
        return jdbc.queryForList("""
                SELECT u.id AS "usuarioId",u.nome,u.email,c.cnpj,c.telefone,c.rua,c.numero,c.bairro,c.cidade,c.cep
                FROM usuario u JOIN cliente c ON c.usuario_id=u.id
                WHERE u.perfil='CLIENTE' AND u.ativo=FALSE ORDER BY u.criado_em
                """);
    }

    @GetMapping("/notificacoes")
    public List<Map<String, Object>> notificacoes() {
        return jdbc.queryForList("""
                SELECT n.id,COALESCE(n.pedido_id,0) AS "pedidoId",n.tipo AS status,
                       n.titulo,n.mensagem,n.criado_em AS data
                FROM notificacao n
                WHERE n.perfil_destino='ADMINISTRADOR'
                ORDER BY n.criado_em DESC,n.id DESC
                """);
    }

    @PatchMapping("/usuarios/{id}/aprovar")
    public Map<String, String> aprovar(@PathVariable long id) {
        var changed = jdbc.update("UPDATE usuario SET ativo=TRUE WHERE id=? AND perfil='CLIENTE'", id);
        return Map.of("mensagem", changed == 1 ? "Cliente aprovado." : "Cadastro não encontrado.");
    }

    @GetMapping("/dashboard")
    public Map<String, Object> dashboard() {
        return Map.of(
                "clientesPendentes", number("SELECT COUNT(*) FROM usuario WHERE perfil='CLIENTE' AND ativo=FALSE"),
                "produtosAtivos", number("SELECT COUNT(*) FROM produto WHERE ativo=TRUE"),
                "pedidosSemana", number("SELECT COUNT(*) FROM pedido WHERE data_pedido >= date_trunc('week',CURRENT_TIMESTAMP)"),
                "vendasSemana", decimal("SELECT COALESCE(SUM(valor_total),0) FROM pedido WHERE status<>'CANCELADO' AND data_pedido >= date_trunc('week',CURRENT_TIMESTAMP)"));
    }

    private long number(String sql) {
        var value = jdbc.queryForObject(sql, Long.class);
        return value == null ? 0 : value;
    }

    private BigDecimal decimal(String sql) {
        var value = jdbc.queryForObject(sql, BigDecimal.class);
        return value == null ? BigDecimal.ZERO : value;
    }
}
