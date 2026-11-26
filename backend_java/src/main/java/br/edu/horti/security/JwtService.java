package br.edu.horti.security;

import com.auth0.jwt.JWT;
import com.auth0.jwt.algorithms.Algorithm;
import com.auth0.jwt.interfaces.DecodedJWT;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Date;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

@Service
public class JwtService {
    private final Algorithm algorithm;

    public JwtService(@Value("${app.jwt-secret}") String secret) {
        this.algorithm = Algorithm.HMAC256(secret);
    }

    public String generate(long id, String email, String nome, String perfil) {
        var now = Instant.now();
        return JWT.create()
                .withIssuer("hortifruti-api")
                .withSubject(email)
                .withClaim("id", id)
                .withClaim("nome", nome)
                .withClaim("perfil", perfil)
                .withIssuedAt(Date.from(now))
                .withExpiresAt(Date.from(now.plus(12, ChronoUnit.HOURS)))
                .sign(algorithm);
    }

    public DecodedJWT verify(String token) {
        return JWT.require(algorithm).withIssuer("hortifruti-api").build().verify(token);
    }
}
