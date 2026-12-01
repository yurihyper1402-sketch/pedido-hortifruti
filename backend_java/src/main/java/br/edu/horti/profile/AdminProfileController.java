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
@RequestMapping("/api/perfil/administrador")
public class AdminProfileController {
    private final JdbcTemplate jdbc;
    private final JwtService jwtService;
    private final PasswordEncoder passwordEncoder;

    public AdminProfileController(
            JdbcTemplate jdbc,
            JwtService jwtService,
            PasswordEncoder passwordEncoder) {
        this.jdbc = jdbc;
        this.jwtService = jwtService;
        this.passwordEncoder = passwordEncoder;
    }

    public record UpdateAdminProfileRequest(
            @NotBlank String nome,
            @Email @NotBlank String email,
            @Size(min = 6) String senha) {}

    @GetMapping
    public Map<String, Object> profile(Authentication authentication) {
        return profileByEmail(authentication.getName());
    }

    @PutMapping
    @Transactional
    public Map<String, Object> update(
            Authentication authentication,
            @Valid @RequestBody UpdateAdminProfileRequest request) {
        var current = profileByEmail(authentication.getName());
        var userId = ((Number) current.get("id")).longValue();
        var email = request.email().trim().toLowerCase(Locale.ROOT);
        var duplicate = jdbc.queryForObject(
                "SELECT COUNT(*) FROM usuario WHERE lower(email)=lower(?) AND id<>?",
                Long.class, email, userId);
        if (duplicate != null && duplicate > 0) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "E-mail já cadastrado.");
        }

        var password = request.senha();
        if (password == null || password.isBlank()) {
            jdbc.update("UPDATE usuario SET nome=?,email=? WHERE id=?",
                    request.nome().trim(), email, userId);
        } else {
            jdbc.update("UPDATE usuario SET nome=?,email=?,senha=? WHERE id=?",
                    request.nome().trim(), email, passwordEncoder.encode(password), userId);
        }

        var updated = profileById(userId);
        var response = new LinkedHashMap<String, Object>();
        response.put("usuario", updated);
        response.put("token", jwtService.generate(
                userId,
                email,
                String.valueOf(updated.get("nome")),
                "ADMINISTRADOR"));
        return response;
    }

    private Map<String, Object> profileByEmail(String email) {
        var profiles = jdbc.queryForList("""
                SELECT id,nome,email,perfil,ativo
                FROM usuario
                WHERE lower(email)=lower(?) AND perfil='ADMINISTRADOR'
                """, email);
        if (profiles.isEmpty()) {
            throw new ResponseStatusException(
                    HttpStatus.NOT_FOUND, "Cadastro de administrador não encontrado.");
        }
        return profiles.get(0);
    }

    private Map<String, Object> profileById(long userId) {
        return jdbc.queryForMap("""
                SELECT id,nome,email,perfil,ativo
                FROM usuario
                WHERE id=? AND perfil='ADMINISTRADOR'
                """, userId);
    }
}
