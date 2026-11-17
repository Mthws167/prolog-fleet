package com.prolog.fleet.web.auth;

import com.prolog.fleet.application.auth.AuthService;
import com.prolog.fleet.application.auth.AuthenticatedUser;
import com.prolog.fleet.application.auth.LoginResult;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirements;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;

@RestController
@RequestMapping("/api/v1/auth")
@Tag(name = "Autenticação")
public class AuthController {

    private final AuthService auth;

    public AuthController(AuthService auth) {
        this.auth = auth;
    }

    public record LoginRequest(
            @NotBlank(message = "Usuário é obrigatório") @Size(max = 60) String username,
            @NotBlank(message = "Senha é obrigatória") @Size(max = 128) String password) {
    }

    public record UserResponse(Long id, String username, String name, String role) {

        static UserResponse from(AuthenticatedUser user) {
            return new UserResponse(user.id(), user.username(), user.name(), user.role().name());
        }
    }

    public record LoginResponse(String accessToken, String tokenType, Instant expiresAt, UserResponse user) {
    }

    @PostMapping("/login")
    @SecurityRequirements
    @Operation(summary = "Autentica e devolve um JWT (Bearer)")
    public LoginResponse login(@Valid @RequestBody LoginRequest request) {
        LoginResult result = auth.login(request.username(), request.password());
        return new LoginResponse(result.accessToken(), "Bearer", result.expiresAt(), UserResponse.from(result.user()));
    }

    @GetMapping("/me")
    @Operation(summary = "Dados do usuário autenticado")
    public UserResponse me(Authentication authentication) {
        return UserResponse.from(auth.current(authentication.getName()));
    }
}
