package br.edu.horti.profile;

import br.edu.horti.security.JwtService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.core.Authentication;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/perfil")
public class CustomerProfileController {
    private final JdbcTemplate jdbc;
    private final JwtService jwtService;
    private final PasswordEncoder passwordEncoder;

    public CustomerProfileController(
            JdbcTemplate jdbc,
            JwtService jwtService,
            PasswordEncoder passwordEncoder) {
        this.jdbc = jdbc;
        this.jwtService = jwtService;
        this.passwordEncoder = passwordEncoder;
    }

    public record UpdateProfileRequest(
            @Email @NotBlank String email,
            @NotBlank String telefone,
            @NotBlank String rua,
            @NotBlank String numero,
            @NotBlank String bairro,
            @NotBlank String cidade,
            @NotBlank String cep,
            @Size(min = 6) String senha) {}

    @GetMapping
    public Map<String, Object> profile(Authentication authentication) {
        return profileByEmail(authentication.getName());
    }

    @PutMapping
    @Transactional
    public Map<String, Object> update(
            Authentication authentication,
            @Valid @RequestBody UpdateProfileRequest request) {
        var userIds = jdbc.queryForList("""
                SELECT u.id
                FROM usuario u JOIN cliente c ON c.usuario_id=u.id
                WHERE lower(u.email)=lower(?) AND u.perfil='CLIENTE'
                """, Long.class, authentication.getName());
        if (userIds.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Cadastro de cliente não encontrado.");
        }

        var userId = userIds.get(0);
        var email = request.email().trim().toLowerCase(Locale.ROOT);
        var duplicate = jdbc.queryForObject("""
                SELECT COUNT(*) FROM usuario WHERE lower(email)=lower(?) AND id<>?
                """, Long.class, email, userId);
        if (duplicate != null && duplicate > 0) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "E-mail já cadastrado.");
        }

        var password = request.senha();
        if (password == null || password.isBlank()) {
            jdbc.update("UPDATE usuario SET email=? WHERE id=?", email, userId);
        } else {
            jdbc.update("UPDATE usuario SET email=?,senha=? WHERE id=?",
                    email, passwordEncoder.encode(password), userId);
        }
        jdbc.update("""
                UPDATE cliente
                SET telefone=?,rua=?,numero=?,bairro=?,cidade=?,cep=?
                WHERE usuario_id=?
                """, request.telefone().trim(), request.rua().trim(), request.numero().trim(),
                request.bairro().trim(), request.cidade().trim(), request.cep().trim(), userId);

        var updated = profileById(userId);
        var response = new LinkedHashMap<>(updated);
        response.put("token", jwtService.generate(
                userId,
                email,
                String.valueOf(updated.get("nome")),
                "CLIENTE"));
        return response;
    }

    private Map<String, Object> profileByEmail(String email) {
        var profiles = jdbc.queryForList("""
                SELECT u.id,u.nome,u.email,u.perfil,u.ativo,c.cnpj,c.telefone,
                       c.rua,c.numero,c.bairro,c.cidade,c.cep
                FROM usuario u JOIN cliente c ON c.usuario_id=u.id
                WHERE lower(u.email)=lower(?) AND u.perfil='CLIENTE'
                """, email);
        if (profiles.isEmpty()) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Cadastro de cliente não encontrado.");
        }
        return profiles.get(0);
    }

    private Map<String, Object> profileById(long userId) {
        return jdbc.queryForMap("""
                SELECT u.id,u.nome,u.email,u.perfil,u.ativo,c.cnpj,c.telefone,
                       c.rua,c.numero,c.bairro,c.cidade,c.cep
                FROM usuario u JOIN cliente c ON c.usuario_id=u.id
                WHERE u.id=? AND u.perfil='CLIENTE'
                """, userId);
    }
}
