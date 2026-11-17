package com.prolog.fleet.application.auth;

import com.prolog.fleet.domain.shared.NotFoundException;
import com.prolog.fleet.domain.user.User;
import com.prolog.fleet.domain.user.UserRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.UUID;

@Service
public class AuthService {

    private final UserRepository users;
    private final PasswordHasher hasher;
    private final TokenIssuer tokens;
    /** Hash usado quando o usuário não existe, para que o tempo de resposta não revele usuários válidos. */
    private final String dummyHash;

    public AuthService(UserRepository users, PasswordHasher hasher, TokenIssuer tokens) {
        this.users = users;
        this.hasher = hasher;
        this.tokens = tokens;
        this.dummyHash = hasher.hash(UUID.randomUUID().toString());
    }

    @Transactional(readOnly = true)
    public LoginResult login(String username, String password) {
        if (username == null || password == null) {
            throw new InvalidCredentialsException();
        }
        User user = users.findByUsername(username.trim().toLowerCase()).orElse(null);
        boolean valid = hasher.matches(password, user == null ? dummyHash : user.passwordHash());
        if (user == null || !valid || !user.active()) {
            throw new InvalidCredentialsException();
        }
        TokenIssuer.IssuedToken token = tokens.issue(user);
        return new LoginResult(token.value(), token.expiresAt(), AuthenticatedUser.from(user));
    }

    @Transactional(readOnly = true)
    public AuthenticatedUser current(String username) {
        return users.findByUsername(username)
                .filter(User::active)
                .map(AuthenticatedUser::from)
                .orElseThrow(() -> new NotFoundException(NotFoundException.Resource.USER, username));
    }
}
