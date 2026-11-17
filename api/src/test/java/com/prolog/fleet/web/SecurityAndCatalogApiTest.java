package com.prolog.fleet.web;

import org.junit.jupiter.api.Test;
import org.springframework.http.MediaType;

import java.util.Map;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.options;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

class SecurityAndCatalogApiTest extends IntegrationTest {

    @Test
    void loginReturnsTokenThatAuthenticatesRequests() throws Exception {
        String response = mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"ADMIN\",\"password\":\"" + ADMIN_PASSWORD + "\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.tokenType").value("Bearer"))
                .andExpect(jsonPath("$.user.role").value("ADMIN"))
                .andReturn().getResponse().getContentAsString();
        String accessToken = json.readTree(response).get("accessToken").asText();

        mvc.perform(get("/api/v1/auth/me").header("Authorization", "Bearer " + accessToken))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.username").value("admin"));
    }

    @Test
    void invalidCredentialsAreGeneric() throws Exception {
        mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"admin\",\"password\":\"errada\"}"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("INVALID_CREDENTIALS"));
        mvc.perform(post("/api/v1/auth/login").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"username\":\"ninguem\",\"password\":\"errada\"}"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.detail").value("Usuário ou senha inválidos"));
    }

    @Test
    void protectedEndpointsRequireValidToken() throws Exception {
        mvc.perform(get("/api/v1/vehicles"))
                .andExpect(status().isUnauthorized())
                .andExpect(jsonPath("$.code").value("UNAUTHORIZED"));
        mvc.perform(get("/api/v1/vehicles").header("Authorization", "Bearer abc.def.ghi"))
                .andExpect(status().isUnauthorized());
        mvc.perform(get("/api/v1/vehicles").header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(header().string("X-Frame-Options", "DENY"));
        mvc.perform(get("/actuator/health")).andExpect(status().isOk());
        mvc.perform(get("/v3/api-docs")).andExpect(status().isOk());
        mvc.perform(get("/actuator/env")).andExpect(status().isUnauthorized());
    }

    @Test
    void openApiDocumentsStandardErrors() throws Exception {
        mvc.perform(get("/v3/api-docs"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.components.schemas.Problem.properties.code").exists())
                .andExpect(jsonPath("$.components.schemas.Problem.properties.errors").exists())
                .andExpect(jsonPath("$.paths['/api/v1/vehicles/{id}/tires'].post.responses['409']").exists())
                .andExpect(jsonPath("$.paths['/api/v1/vehicles/{id}/tires'].post.responses['422']").exists())
                .andExpect(jsonPath("$.paths['/api/v1/vehicles/{id}'].get.responses['404']").exists())
                .andExpect(jsonPath("$.paths['/api/v1/vehicles'].get.responses['400'].description")
                        .value(org.hamcrest.Matchers.containsString("INVALID_SORT")))
                .andExpect(jsonPath("$.paths['/api/v1/auth/login'].post.responses['429']").exists());
    }

    @Test
    void corsAllowsOnlyConfiguredOrigins() throws Exception {
        mvc.perform(options("/api/v1/vehicles").header("Origin", "http://localhost:5173")
                        .header("Access-Control-Request-Method", "GET"))
                .andExpect(status().isOk())
                .andExpect(header().string("Access-Control-Allow-Origin", "http://localhost:5173"));
        mvc.perform(options("/api/v1/vehicles").header("Origin", "http://evil.example")
                        .header("Access-Control-Request-Method", "GET"))
                .andExpect(status().isForbidden());
    }

    @Test
    void catalogEndpoints() throws Exception {
        getJson("/api/v1/products?search=FILTRO").andExpect(jsonPath("$.totalElements").value(1));
        postJson("/api/v1/products", Map.of("name", "Filtro de ar", "unit", "UNIT", "unitCost", 120.5, "stockQuantity", 4))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.id").isNumber());
        postJson("/api/v1/products", Map.of("name", "FILTRO DE AR", "unit", "UNIT", "unitCost", 1, "stockQuantity", 1))
                .andExpect(status().isConflict());

        getJson("/api/v1/service-types").andExpect(jsonPath("$.length()").value(8));

        postJson("/api/v1/suppliers", Map.of("name", "Oficina X", "cnpj", "12.345.678/0001-95"))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.cnpj").value("12.345.678/0001-95"));
        postJson("/api/v1/suppliers", Map.of("name", "Oficina Y", "cnpj", "12.345.678/0001-96"))
                .andExpect(status().isUnprocessableEntity())
                .andExpect(jsonPath("$.code").value("INVALID_CNPJ"));
        getJson("/api/v1/suppliers?search=44555").andExpect(jsonPath("$.content[0].name").value("Recapadora Sul Pneus Ltda"));

        postJson("/api/v1/collaborators", Map.of("name", "Paula Reis", "role", "MECHANIC"))
                .andExpect(status().isCreated());
        getJson("/api/v1/collaborators?role=MECHANIC").andExpect(jsonPath("$.totalElements").value(2));
    }

    @Test
    void searchIgnoresAccentsAndCase() throws Exception {
        // "oleo" encontra "Filtro de óleo" e "Óleo de motor 15W40"
        getJson("/api/v1/products?search=OLEO").andExpect(jsonPath("$.totalElements").value(2));
        getJson("/api/v1/products?search=lampada").andExpect(jsonPath("$.content[0].name").value("Lâmpada farol H7"));
        getJson("/api/v1/collaborators?search=joao").andExpect(jsonPath("$.content[0].name").value("João Pereira"));
        // o termo com acento também encontra o texto sem acento
        getJson("/api/v1/vehicles?search=volkswágen").andExpect(jsonPath("$.totalElements").value(3));
        // curingas continuam escapados
        getJson("/api/v1/products?search=%25").andExpect(jsonPath("$.totalElements").value(0));
    }
}
