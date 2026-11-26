package br.edu.horti.auth;

import br.edu.horti.security.JwtService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.sql.PreparedStatement;
import java.sql.Statement;
import java.util.List;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.jdbc.support.GeneratedKeyHolder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/auth")
public class AuthController {
    private final JdbcTemplate jdbc;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;
    private final GoogleTokenService googleTokenService;

    public AuthController(JdbcTemplate jdbc, PasswordEncoder passwordEncoder, JwtService jwtService,
                          GoogleTokenService googleTokenService) {
        this.jdbc = jdbc;
        this.passwordEncoder = passwordEncoder;
        this.jwtService = jwtService;
        this.googleTokenService = googleTokenService;
    }

    public record LoginRequest(@Email @NotBlank String email, @NotBlank String senha) {}
    public record GoogleRequest(@NotBlank String idToken) {}
    public record CadastroRequest(@NotBlank String nome, @Email @NotBlank String email,
                                  @NotBlank @Size(min = 6) String senha, @NotBlank String cnpj,
                                  @NotBlank String telefone, @NotBlank String rua,
                                  @NotBlank String numero, @NotBlank String bairro,
                                  @NotBlank String cidade, @NotBlank String cep) {}

    @PostMapping("/login")
    public Map<String, Object> login(@Valid @RequestBody LoginRequest request) {
        var users = findByEmail(request.email());
        if (users.isEmpty() || users.get(0).get("senha") == null ||
                !passwordEncoder.matches(request.senha(), String.valueOf(users.get(0).get("senha")))) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "E-mail ou senha inválidos.");
        }
        return session(users.get(0));
    }

    @PostMapping("/google")
    public Map<String, Object> google(@Valid @RequestBody GoogleRequest request) {
        var google = googleTokenService.verify(request.idToken());
        var email = String.valueOf(google.get("email")).toLowerCase();
        var users = findByEmail(email);
        if (users.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN,
                    "Conta Google validada. Complete o cadastro do cliente com CNPJ e endereço.");
        }
        return session(users.get(0));
    }

    @PostMapping("/cadastro")
    @Transactional
    public Map<String, String> cadastro(@Valid @RequestBody CadastroRequest request) {
        if (!findByEmail(request.email()).isEmpty()) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "E-mail já cadastrado.");
        }
        var key = new GeneratedKeyHolder();
        jdbc.update(connection -> {
            PreparedStatement statement = connection.prepareStatement(
                    "INSERT INTO usuario(nome,email,senha,perfil,ativo) VALUES (?,?,?,?,FALSE)",
                    Statement.RETURN_GENERATED_KEYS);
            statement.setString(1, request.nome());
            statement.setString(2, request.email().toLowerCase());
            statement.setString(3, passwordEncoder.encode(request.senha()));
            statement.setString(4, "CLIENTE");
            return statement;
        }, key);
        var userId = key.getKey().longValue();
        jdbc.update("""
                INSERT INTO cliente(usuario_id,nome,cnpj,telefone,rua,numero,bairro,cidade,cep)
                VALUES (?,?,?,?,?,?,?,?,?)
                """, userId, request.nome(), request.cnpj(), request.telefone(), request.rua(), request.numero(),
                request.bairro(), request.cidade(), request.cep());
        return Map.of("mensagem", "Cadastro enviado para aprovação.");
    }

    private List<Map<String, Object>> findByEmail(String email) {
        return jdbc.queryForList("SELECT id,nome,email,senha,perfil,ativo FROM usuario WHERE lower(email)=lower(?)", email);
    }

    private Map<String, Object> session(Map<String, Object> user) {
        if (!Boolean.TRUE.equals(user.get("ativo"))) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Cadastro aguardando aprovação do administrador.");
        }
        var id = ((Number) user.get("id")).longValue();
        var email = String.valueOf(user.get("email"));
        var nome = String.valueOf(user.get("nome"));
        var perfil = String.valueOf(user.get("perfil"));
        return Map.of(
                "token", jwtService.generate(id, email, nome, perfil),
                "usuario", Map.of("id", id, "nome", nome, "email", email, "perfil", perfil, "ativo", true));
    }
}
