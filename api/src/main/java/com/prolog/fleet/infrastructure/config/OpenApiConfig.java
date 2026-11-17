package com.prolog.fleet.infrastructure.config;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.PathItem;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.media.ArraySchema;
import io.swagger.v3.oas.models.media.Content;
import io.swagger.v3.oas.models.media.IntegerSchema;
import io.swagger.v3.oas.models.media.MediaType;
import io.swagger.v3.oas.models.media.ObjectSchema;
import io.swagger.v3.oas.models.media.Schema;
import io.swagger.v3.oas.models.media.StringSchema;
import io.swagger.v3.oas.models.responses.ApiResponse;
import io.swagger.v3.oas.models.responses.ApiResponses;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;
import org.springdoc.core.customizers.OpenApiCustomizer;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
class OpenApiConfig {

    private static final String BEARER = "bearerAuth";
    private static final String PROBLEM = "Problem";
    private static final String LOGIN_PATH = "/api/v1/auth/login";

    @Bean
    OpenAPI fleetOpenApi() {
        return new OpenAPI()
                .info(new Info()
                        .title("Prolog Fleet API")
                        .version("v1")
                        .description("Gestão de frota: veículos, pneus (vínculo por posição do diagrama) e "
                                + "Ordens de Serviço Avulsas. Autentique em POST /api/v1/auth/login e use o token "
                                + "no botão Authorize. Erros seguem RFC 7807 com um code estável (schema Problem)."))
                .components(new Components()
                        .addSecuritySchemes(BEARER, new SecurityScheme()
                                .type(SecurityScheme.Type.HTTP).scheme("bearer").bearerFormat("JWT")))
                .addSecurityItem(new SecurityRequirement().addList(BEARER));
    }

    /** Documenta em todas as operações as respostas de erro padronizadas pelo GlobalExceptionHandler. */
    @Bean
    OpenApiCustomizer standardErrorResponses() {
        return openApi -> {
            // Registrado aqui (e não no bean OpenAPI) porque o springdoc recria os schemas ao gerar o documento.
            openApi.getComponents().addSchemas(PROBLEM, problemSchema());
            addStandardErrors(openApi);
        };
    }

    private static void addStandardErrors(OpenAPI openApi) {
        openApi.getPaths().forEach((path, item) -> item.readOperationsMap().forEach((method, op) -> {
            ApiResponses responses = op.getResponses();
            boolean login = LOGIN_PATH.equals(path);
            boolean write = method != PathItem.HttpMethod.GET;
            addIfAbsent(responses, "400", "Requisição inválida: VALIDATION_ERROR (com errors[] por campo), "
                    + "MALFORMED_REQUEST ou INVALID_SORT");
            addIfAbsent(responses, "401", login
                    ? "Usuário ou senha inválidos (INVALID_CREDENTIALS)"
                    : "Token ausente, inválido ou expirado (UNAUTHORIZED)");
            if (path.contains("{")) {
                addIfAbsent(responses, "404", "Recurso não encontrado (ex.: VEHICLE_NOT_FOUND, TIRE_NOT_FOUND, SERVICE_ORDER_NOT_FOUND)");
            }
            if (write && !login) {
                addIfAbsent(responses, "409", "Conflito: registro duplicado ou alterado por outra operação "
                        + "(ex.: POSITION_OCCUPIED, TIRE_ALREADY_MOUNTED, CONCURRENT_UPDATE)");
                addIfAbsent(responses, "422", "Regra de negócio violada (ex.: AXLE_DIMENSION_MISMATCH, AXLE_UNBALANCED, "
                        + "ITEM_ALREADY_RESOLVED, SERVICE_ORDER_CLOSED, UNSUPPORTED_FILE_TYPE)");
            }
            if (login) {
                addIfAbsent(responses, "429", "Muitas tentativas de login (TOO_MANY_LOGIN_ATTEMPTS)");
            }
        }));
    }

    private static void addIfAbsent(ApiResponses responses, String status, String description) {
        if (responses.containsKey(status)) {
            return;
        }
        responses.addApiResponse(status, new ApiResponse()
                .description(description)
                .content(new Content().addMediaType("application/problem+json",
                        new MediaType().schema(new Schema<>().$ref("#/components/schemas/" + PROBLEM)))));
    }

    private static Schema<?> problemSchema() {
        Schema<?> fieldError = new ObjectSchema()
                .addProperty("field", new StringSchema().example("plate"))
                .addProperty("message", new StringSchema().example("Placa inválida"));
        return new ObjectSchema()
                .description("Erro no formato RFC 7807 (application/problem+json) com code estável para o client")
                .addProperty("title", new StringSchema().example("Unprocessable Entity"))
                .addProperty("status", new IntegerSchema().example(422))
                .addProperty("detail", new StringSchema().example("A posição 111 já possui um pneu aplicado"))
                .addProperty("instance", new StringSchema().example("/api/v1/vehicles/1/tires"))
                .addProperty("code", new StringSchema().example("POSITION_OCCUPIED"))
                .addProperty("errors", new ArraySchema().items(fieldError)
                        .description("Presente em VALIDATION_ERROR: um item por campo inválido"));
    }
}
