import { useEffect } from 'react';
import { Navigate, Outlet, useLocation } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import { authApi } from '@/api/endpoints';
import { queryKeys } from '@/lib/queryKeys';
import { useAuthStore } from '@/store/authStore';

/** Protege as rotas internas e valida a sessão no servidor (GET /auth/me) ao entrar no app. */
export function RequireAuth() {
  const location = useLocation();
  const token = useAuthStore((s) => s.token);
  const isAuthenticated = useAuthStore((s) => s.isAuthenticated);
  const setUser = useAuthStore((s) => s.setUser);
  const logout = useAuthStore((s) => s.logout);
  const authenticated = Boolean(token) && isAuthenticated();

  const me = useQuery({
    queryKey: queryKeys.me,
    queryFn: authApi.me,
    enabled: authenticated,
    staleTime: 5 * 60_000,
    retry: false,
  });

  useEffect(() => {
    if (me.data) setUser(me.data);
  }, [me.data, setUser]);

  useEffect(() => {
    if (token && !isAuthenticated()) logout('expired');
  }, [token, isAuthenticated, logout]);

  if (!authenticated) {
    return <Navigate to="/login" replace state={{ from: location.pathname + location.search }} />;
  }
  return <Outlet />;
}
