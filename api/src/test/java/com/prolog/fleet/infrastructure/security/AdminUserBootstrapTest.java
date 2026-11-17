package com.prolog.fleet.infrastructure.security;

import com.prolog.fleet.application.auth.PasswordHasher;
import com.prolog.fleet.domain.user.User;
import com.prolog.fleet.domain.user.UserRepository;
import com.prolog.fleet.domain.user.UserRole;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.time.Duration;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class AdminUserBootstrapTest {

    @Mock UserRepository users;
    @Mock PasswordHasher hasher;

    AdminUserBootstrap bootstrap(String username, String password) {
        SecurityProperties properties = new SecurityProperties("x".repeat(32), Duration.ofHours(8), List.of(), false,
                new SecurityProperties.Admin(username, password, null),
                new SecurityProperties.LoginRateLimit(10, Duration.ofMinutes(1)));
        return new AdminUserBootstrap(users, hasher, properties);
    }

    User existing() {
        return new User(1L, "admin", "old-hash", "Administrador", UserRole.ADMIN, true);
    }

    @Test
    void createsAdminWhenMissing() {
        when(users.findByUsername("admin")).thenReturn(Optional.empty());
        when(hasher.hash("Prolog@2026")).thenReturn("hash");

        bootstrap("Admin", "Prolog@2026").run(null);

        ArgumentCaptor<User> saved = ArgumentCaptor.forClass(User.class);
        verify(users).save(saved.capture());
        assertThat(saved.getValue().username()).isEqualTo("admin");
        assertThat(saved.getValue().passwordHash()).isEqualTo("hash");
    }

    @Test
    void updatesPasswordWhenEnvironmentChanged() {
        when(users.findByUsername("admin")).thenReturn(Optional.of(existing()));
        when(hasher.matches("NovaSenha@2027", "old-hash")).thenReturn(false);
        when(hasher.hash("NovaSenha@2027")).thenReturn("new-hash");

        bootstrap("admin", "NovaSenha@2027").run(null);

        ArgumentCaptor<User> saved = ArgumentCaptor.forClass(User.class);
        verify(users).save(saved.capture());
        assertThat(saved.getValue().id()).isEqualTo(1L);
        assertThat(saved.getValue().passwordHash()).isEqualTo("new-hash");
    }

    @Test
    void keepsAdminWhenPasswordIsTheSame() {
        when(users.findByUsername("admin")).thenReturn(Optional.of(existing()));
        when(hasher.matches("Prolog@2026", "old-hash")).thenReturn(true);

        bootstrap("admin", "Prolog@2026").run(null);

        verify(users, never()).save(any());
    }

    @Test
    void rejectsShortPasswordAndSkipsWhenNotConfigured() {
        assertThatThrownBy(() -> bootstrap("admin", "curta").run(null)).isInstanceOf(IllegalStateException.class);

        bootstrap("", "").run(null);
        verify(users, never()).findByUsername(any());
    }
}
