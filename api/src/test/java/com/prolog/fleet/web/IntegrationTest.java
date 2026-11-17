package com.prolog.fleet.web;

import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;
import com.prolog.fleet.application.auth.PasswordHasher;
import com.prolog.fleet.application.auth.TokenIssuer;
import com.prolog.fleet.domain.user.User;
import com.prolog.fleet.domain.user.UserRepository;
import com.prolog.fleet.domain.user.UserRole;
import io.zonky.test.db.AutoConfigureEmbeddedDatabase;
import io.zonky.test.db.AutoConfigureEmbeddedDatabase.DatabaseProvider;
import io.zonky.test.db.AutoConfigureEmbeddedDatabase.DatabaseType;
import io.zonky.test.db.AutoConfigureEmbeddedDatabase.RefreshMode;
import org.junit.jupiter.api.BeforeEach;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;
import org.springframework.test.web.servlet.request.AbstractMockHttpServletRequestBuilder;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.patch;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;

/**
 * Base dos testes de integração: sobe a aplicação inteira contra um PostgreSQL real embarcado,
 * aplica as migrations Flyway (schema + seed) e restaura o banco após cada teste.
 */
@SpringBootTest(properties = {
        "app.security.jwt-secret=test-secret-with-more-than-32-characters!!",
        "app.security.admin.username=",
        "app.security.admin.password=",
        "app.storage.path=${java.io.tmpdir}/prolog-fleet-test-uploads"
})
@AutoConfigureMockMvc
@AutoConfigureEmbeddedDatabase(type = DatabaseType.POSTGRES, provider = DatabaseProvider.ZONKY,
        refresh = RefreshMode.AFTER_EACH_TEST_METHOD)
public abstract class IntegrationTest {

    protected static final String ADMIN_PASSWORD = "Admin@12345";
    private static String adminHash;

    @Autowired protected MockMvc mvc;
    @Autowired protected ObjectMapper json;
    @Autowired protected JdbcTemplate jdbc;
    @Autowired private TokenIssuer tokens;
    @Autowired private UserRepository users;
    @Autowired private PasswordHasher hasher;

    protected String token;

    @BeforeEach
    void authenticate() {
        if (adminHash == null) {
            adminHash = hasher.hash(ADMIN_PASSWORD);
        }
        User admin = users.findByUsername("admin")
                .orElseGet(() -> users.save(User.create("admin", adminHash, "Administrador", UserRole.ADMIN)));
        token = tokens.issue(admin).value();
    }

    protected ResultActions perform(AbstractMockHttpServletRequestBuilder<?> request) throws Exception {
        return mvc.perform(request.header("Authorization", "Bearer " + token));
    }

    protected ResultActions getJson(String url, Object... vars) throws Exception {
        return perform(get(url, vars));
    }

    protected ResultActions postJson(String url, Object body, Object... vars) throws Exception {
        return perform(post(url, vars).contentType(MediaType.APPLICATION_JSON).content(json.writeValueAsString(body)));
    }

    protected ResultActions putJson(String url, Object body, Object... vars) throws Exception {
        return perform(put(url, vars).contentType(MediaType.APPLICATION_JSON).content(json.writeValueAsString(body)));
    }

    protected ResultActions patchJson(String url, Object body, Object... vars) throws Exception {
        return perform(patch(url, vars).contentType(MediaType.APPLICATION_JSON).content(json.writeValueAsString(body)));
    }

    protected ResultActions deleteJson(String url, Object... vars) throws Exception {
        return perform(delete(url, vars));
    }

    protected JsonNode body(ResultActions result) throws Exception {
        return json.readTree(result.andReturn().getResponse().getContentAsString());
    }

    protected long vehicleId(String plate) {
        return jdbc.queryForObject("select id from vehicle where plate = ?", Long.class, plate);
    }

    protected long tireId(String fireNumber) {
        return jdbc.queryForObject("select id from tire where fire_number = ?", Long.class, fireNumber);
    }

    protected long id(String sql, Object... args) {
        return jdbc.queryForObject(sql, Long.class, args);
    }
}
