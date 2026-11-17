import { useForm } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';
import { useMutation } from '@tanstack/react-query';
import { Navigate, useLocation, useNavigate } from 'react-router-dom';
import { LogIn } from 'lucide-react';
import { authApi } from '@/api/endpoints';
import { ApiError } from '@/api/http';
import { useAuthStore } from '@/store/authStore';
import { Button, ChevronPattern, Logo, TextField } from '@/design-system';
import styles from './LoginPage.module.css';

const schema = z.object({
  username: z.string().trim().min(1, 'Informe o usuário').max(60),
  password: z.string().min(1, 'Informe a senha').max(128),
});

type FormValues = z.output<typeof schema>;
type FormValuesInput = z.input<typeof schema>;

export default function LoginPage() {
  const navigate = useNavigate();
  const location = useLocation();
  const login = useAuthStore((s) => s.login);
  const logoutReason = useAuthStore((s) => s.logoutReason);
  const isAuthenticated = useAuthStore((s) => s.isAuthenticated);
  const from = (location.state as { from?: string } | null)?.from ?? '/';

  const { register, handleSubmit, formState } = useForm<FormValuesInput, unknown, FormValues>({ resolver: zodResolver(schema) });
  const mutation = useMutation({
    mutationFn: (values: FormValues) => authApi.login(values.username, values.password),
    onSuccess: (data) => {
      login(data.accessToken, data.expiresAt, data.user);
      navigate(from, { replace: true });
    },
  });

  if (isAuthenticated()) return <Navigate to={from} replace />;

  const error = mutation.error ? ApiError.from(mutation.error).message : null;

  return (
    <div className={styles.page}>
      <aside className={styles.brand}>
        <Logo inverse />
        <div className={styles.brandText}>
          <p className={styles.kicker}>Gestão de frota</p>
          <h1 className={styles.headline}>Veículos, pneus e ordens de serviço em um só lugar.</h1>
        </div>
        <ChevronPattern className={styles.pattern} />
      </aside>

      <main className={styles.formArea}>
        <div className={styles.formCard}>
          <div className={styles.mobileLogo}>
            <Logo />
          </div>
          <h2 className={styles.title}>Entrar</h2>
          <p className={styles.subtitle}>Use suas credenciais para acessar o painel.</p>

          {logoutReason === 'expired' && !error && (
            <p className={styles.notice} role="status">
              Sua sessão expirou. Entre novamente.
            </p>
          )}
          {error && (
            <p className={styles.error} role="alert">
              {error}
            </p>
          )}

          <form className={styles.form} onSubmit={handleSubmit((values) => mutation.mutate(values))} noValidate>
            <TextField label="Usuário" autoComplete="username" required error={formState.errors.username?.message} {...register('username')} />
            <TextField
              label="Senha"
              type="password"
              autoComplete="current-password"
              required
              error={formState.errors.password?.message}
              {...register('password')}
            />
            <Button type="submit" fullWidth loading={mutation.isPending} icon={<LogIn size={18} />}>
              Entrar
            </Button>
          </form>
        </div>
      </main>
    </div>
  );
}
