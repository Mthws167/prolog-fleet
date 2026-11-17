package com.prolog.fleet.infrastructure.config;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
class OpenApiConfig {

    private static final String BEARER = "bearerAuth";

    @Bean
    OpenAPI fleetOpenApi() {
        return new OpenAPI()
                .info(new Info()
                        .title("Prolog Fleet API")
                        .version("v1")
                        .description("Gestão de frota: veículos, pneus (vínculo por posição do diagrama) e "
                                + "Ordens de Serviço Avulsas. Autentique em POST /api/v1/auth/login e use o token "
                                + "no botão Authorize."))
                .components(new Components().addSecuritySchemes(BEARER, new SecurityScheme()
                        .type(SecurityScheme.Type.HTTP).scheme("bearer").bearerFormat("JWT")))
                .addSecurityItem(new SecurityRequirement().addList(BEARER));
    }
}
