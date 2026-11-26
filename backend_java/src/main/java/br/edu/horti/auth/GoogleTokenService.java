package br.edu.horti.auth;

import java.util.Map;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;
import org.springframework.web.server.ResponseStatusException;

@Service
public class GoogleTokenService {
    private final RestClient restClient = RestClient.create("https://oauth2.googleapis.com");
    private final String clientId;

    public GoogleTokenService(@Value("${app.google-client-id}") String clientId) {
        this.clientId = clientId;
    }

    @SuppressWarnings("unchecked")
    public Map<String, Object> verify(String idToken) {
        if (clientId.isBlank()) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "Login Google ainda não configurado.");
        }
        try {
            var payload = restClient.get().uri(uri -> uri.path("/tokeninfo").queryParam("id_token", idToken).build())
                    .retrieve().body(Map.class);
            if (payload == null || !clientId.equals(payload.get("aud")) || !"true".equals(String.valueOf(payload.get("email_verified")))) {
                throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Token Google inválido.");
            }
            return (Map<String, Object>) payload;
        } catch (ResponseStatusException error) {
            throw error;
        } catch (Exception error) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Não foi possível validar o login Google.");
        }
    }
}
