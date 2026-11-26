package br.edu.horti.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Component;

@Component
public class DataInitializer implements ApplicationRunner {
    private final JdbcTemplate jdbc;
    private final PasswordEncoder encoder;
    private final String email;
    private final String password;

    public DataInitializer(JdbcTemplate jdbc, PasswordEncoder encoder,
                           @Value("${app.admin-email}") String email,
                           @Value("${app.admin-password}") String password) {
        this.jdbc = jdbc;
        this.encoder = encoder;
        this.email = email.toLowerCase();
        this.password = password;
    }

    @Override
    public void run(ApplicationArguments args) {
        var count = jdbc.queryForObject("SELECT COUNT(*) FROM usuario WHERE email = ?", Long.class, email);
        if (count != null && count == 0) {
            jdbc.update("INSERT INTO usuario(nome,email,senha,perfil,ativo) VALUES (?,?,?,?,TRUE)",
                    "Administrador Horti", email, encoder.encode(password), "ADMINISTRADOR");
        }
    }
}
