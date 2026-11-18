import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'api/api_client.dart';
import 'api/endpoints.dart';
import 'api/models.dart';

/// Sessão autenticada. Papel equivalente ao store Zustand do client React: só guarda token e usuário.
class Session {
  const Session({required this.token, required this.expiresAt, required this.user});

  final String token;
  final DateTime expiresAt;
  final User user;

  bool get isExpired => !DateTime.now().isBefore(expiresAt);
}

class SessionState {
  const SessionState({this.session, this.expired = false, this.restored = false});

  final Session? session;

  /// A sessão terminou por 401 (token expirado ou inválido): o login mostra o aviso.
  final bool expired;

  /// O armazenamento já foi lido (evita redirecionar para o login antes de restaurar a sessão).
  final bool restored;

  bool get isAuthenticated => session != null;
}

/// Onde a sessão fica guardada entre aberturas do app (Keychain/Keystore no celular).
abstract class SessionStorage {
  Future<String?> read();
  Future<void> write(String value);
  Future<void> clear();
}

class SecureSessionStorage implements SessionStorage {
  static const _key = 'prolog-fleet-session';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String value) => _storage.write(key: _key, value: value);

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

final sessionStorageProvider = Provider<SessionStorage>((ref) => SecureSessionStorage());

final baseUrlProvider = Provider<String>((ref) => defaultBaseUrl());

/// Cliente da API: injeta o token da sessão e encerra a sessão em qualquer 401.
final apiProvider = Provider<FleetApi>((ref) {
  final dio = createDio(
    baseUrl: ref.watch(baseUrlProvider),
    token: () => ref.read(sessionProvider).session?.token,
    onUnauthorized: () => ref.read(sessionProvider.notifier).expire(),
  );
  return FleetApi(dio);
});

final sessionProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() {
    _restore();
    return const SessionState();
  }

  Future<void> _restore() async {
    Session? session;
    try {
      final raw = await ref.read(sessionStorageProvider).read();
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        session = Session(
          token: j['token'] as String,
          expiresAt: DateTime.parse(j['expiresAt'] as String),
          user: User.fromJson(j['user'] as Map<String, dynamic>),
        );
        if (session.isExpired) session = null;
      }
    } catch (_) {
      session = null;
    }
    state = SessionState(session: session, restored: true);
  }

  Future<void> login(String username, String password) async {
    final response = await ref.read(apiProvider).login(username.trim(), password);
    final session = Session(token: response.accessToken, expiresAt: response.expiresAt, user: response.user);
    await ref.read(sessionStorageProvider).write(
          jsonEncode({'token': session.token, 'expiresAt': session.expiresAt.toUtc().toIso8601String(), 'user': session.user.toJson()}),
        );
    state = SessionState(session: session, restored: true);
  }

  Future<void> logout() async {
    await ref.read(sessionStorageProvider).clear();
    state = const SessionState(restored: true);
  }

  /// 401 vindo da API: limpa a sessão e sinaliza que ela expirou.
  Future<void> expire() async {
    if (!state.isAuthenticated) return;
    await ref.read(sessionStorageProvider).clear();
    state = const SessionState(restored: true, expired: true);
  }
}
