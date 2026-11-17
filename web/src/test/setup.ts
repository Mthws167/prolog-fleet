import '@testing-library/jest-dom/vitest';
import { cleanup } from '@testing-library/react';
import { afterAll, afterEach, beforeAll, vi } from 'vitest';
import { server } from './server';
import { resetDb } from './db';
import { useAuthStore } from '@/store/authStore';

beforeAll(() => server.listen({ onUnhandledRequest: 'error' }));
afterEach(() => {
  cleanup();
  server.resetHandlers();
  resetDb();
  sessionStorage.clear();
  useAuthStore.setState({ token: null, expiresAt: null, user: null, logoutReason: null });
});
afterAll(() => server.close());

window.scrollTo = vi.fn() as unknown as typeof window.scrollTo;
if (!URL.createObjectURL) {
  URL.createObjectURL = vi.fn(() => 'blob:mock');
  URL.revokeObjectURL = vi.fn();
}
