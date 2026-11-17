import { create } from 'zustand';
import { createJSONStorage, persist } from 'zustand/middleware';
import type { User } from '@/api/types';

type LogoutReason = 'manual' | 'expired';

interface AuthState {
  token: string | null;
  expiresAt: string | null;
  user: User | null;
  logoutReason: LogoutReason | null;
  login: (token: string, expiresAt: string, user: User) => void;
  setUser: (user: User) => void;
  logout: (reason?: LogoutReason) => void;
  isAuthenticated: () => boolean;
}

/**
 * Sessão do usuário. Persistida em sessionStorage (some ao fechar a aba) para reduzir a janela de
 * exposição do token; nunca em localStorage.
 */
export const useAuthStore = create<AuthState>()(
  persist(
    (set, get) => ({
      token: null,
      expiresAt: null,
      user: null,
      logoutReason: null,
      login: (token, expiresAt, user) => set({ token, expiresAt, user, logoutReason: null }),
      setUser: (user) => set({ user }),
      logout: (reason = 'manual') => {
        if (get().token) set({ token: null, expiresAt: null, user: null, logoutReason: reason });
      },
      isAuthenticated: () => {
        const { token, expiresAt } = get();
        return Boolean(token && expiresAt && new Date(expiresAt).getTime() > Date.now());
      },
    }),
    {
      name: 'prolog-fleet-auth',
      storage: createJSONStorage(() => sessionStorage),
      partialize: (s) => ({ token: s.token, expiresAt: s.expiresAt, user: s.user }),
    },
  ),
);
