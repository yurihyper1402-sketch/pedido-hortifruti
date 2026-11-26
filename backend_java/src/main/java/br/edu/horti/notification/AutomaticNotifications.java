package br.edu.horti.notification;

import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

@Component
public class AutomaticNotifications {
    private final JdbcTemplate jdbc;

    public AutomaticNotifications(JdbcTemplate jdbc) {
        this.jdbc = jdbc;
    }

    @Scheduled(fixedDelay = 60000)
    @Transactional
    public void process() {
        jdbc.update("""
                INSERT INTO notificacao(usuario_id,perfil_destino,titulo,mensagem,tipo)
                SELECT u.id,'CLIENTE','Novos preços disponíveis',
                       'Uma nova tabela de preços entrou em vigor.','NOVA_TABELA_PRECOS'
                FROM usuario u
                WHERE u.perfil='CLIENTE' AND u.ativo=TRUE
                  AND EXISTS (
                    SELECT 1 FROM preco_produto pp
                    WHERE pp.data_inicio<=CURRENT_TIMESTAMP AND pp.notificado_em IS NULL
                  )
                """);
        jdbc.update("""
                UPDATE preco_produto SET notificado_em=CURRENT_TIMESTAMP
                WHERE data_inicio<=CURRENT_TIMESTAMP AND notificado_em IS NULL
                """);

        jdbc.update("""
                UPDATE pedido SET status='PAGAMENTO_EM_ATRASO'
                WHERE status='ENTREGUE'
                  AND COALESCE(entregue_em,data_pedido) < CURRENT_TIMESTAMP - INTERVAL '30 days'
                """);
        jdbc.update("""
                INSERT INTO pedido_status_evento(pedido_id,status)
                SELECT p.id,'PAGAMENTO_EM_ATRASO' FROM pedido p
                WHERE p.status='PAGAMENTO_EM_ATRASO'
                  AND NOT EXISTS (
                    SELECT 1 FROM pedido_status_evento e
                    WHERE e.pedido_id=p.id AND e.status='PAGAMENTO_EM_ATRASO'
                  )
                """);
        jdbc.update("""
                INSERT INTO notificacao(usuario_id,perfil_destino,pedido_id,titulo,mensagem,tipo)
                SELECT u.id,'CLIENTE',p.id,'Pagamento em atraso',
                       'O pagamento do pedido #' || p.id || ' está em atraso. Novas compras foram bloqueadas.',
                       'PAGAMENTO_EM_ATRASO'
                FROM pedido p JOIN cliente c ON c.id=p.cliente_id JOIN usuario u ON u.id=c.usuario_id
                WHERE p.status='PAGAMENTO_EM_ATRASO'
                  AND NOT EXISTS (
                    SELECT 1 FROM notificacao n
                    WHERE n.pedido_id=p.id AND n.tipo='PAGAMENTO_EM_ATRASO'
                  )
                """);
    }
}
