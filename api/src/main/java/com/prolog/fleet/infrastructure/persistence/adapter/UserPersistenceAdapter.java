package com.prolog.fleet.infrastructure.persistence.adapter;

import com.prolog.fleet.domain.user.User;
import com.prolog.fleet.domain.user.UserRepository;
import com.prolog.fleet.domain.user.UserRole;
import com.prolog.fleet.infrastructure.persistence.entity.UserEntity;
import com.prolog.fleet.infrastructure.persistence.repository.UserJpaRepository;
import org.springframework.stereotype.Component;

import java.util.Optional;

@Component
class UserPersistenceAdapter implements UserRepository {

    private final UserJpaRepository users;

    UserPersistenceAdapter(UserJpaRepository users) {
        this.users = users;
    }

    @Override
    public Optional<User> findByUsername(String username) {
        return users.findByUsername(username).map(UserPersistenceAdapter::toDomain);
    }

    @Override
    public boolean existsByUsername(String username) {
        return users.existsByUsername(username);
    }

    @Override
    public User save(User user) {
        if (user.id() == null) {
            return toDomain(users.save(new UserEntity(user.username(), user.passwordHash(), user.name(),
                    user.role().name(), user.active())));
        }
        UserEntity entity = users.findById(user.id()).orElseThrow();
        entity.setPasswordHash(user.passwordHash());
        entity.setName(user.name());
        entity.setRole(user.role().name());
        entity.setActive(user.active());
        return toDomain(users.save(entity));
    }

    private static User toDomain(UserEntity e) {
        return new User(e.getId(), e.getUsername(), e.getPasswordHash(), e.getName(), UserRole.valueOf(e.getRole()),
                e.isActive());
    }
}
