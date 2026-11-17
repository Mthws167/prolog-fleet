package com.prolog.fleet.application.auth;

import java.time.Instant;

public record LoginResult(String accessToken, Instant expiresAt, AuthenticatedUser user) {
}
