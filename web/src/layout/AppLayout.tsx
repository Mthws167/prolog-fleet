import { useEffect, useRef, useState } from 'react';
import { NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom';
import { useQueryClient } from '@tanstack/react-query';
import clsx from 'clsx';
import {
  Building2,
  CircleDot,
  ClipboardList,
  LayoutDashboard,
  LogOut,
  Menu,
  Package,
  Truck,
  Users,
  X,
} from 'lucide-react';
import { IconButton, Logo } from '@/design-system';
import { useAuthStore } from '@/store/authStore';
import styles from './AppLayout.module.css';

const NAV = [
  { to: '/', label: 'Painel', icon: LayoutDashboard, end: true },
  { to: '/veiculos', label: 'Veículos', icon: Truck },
  { to: '/pneus', label: 'Pneus', icon: CircleDot },
  { to: '/ordens-servico', label: 'Ordens de serviço', icon: ClipboardList },
];

const CATALOG = [
  { to: '/cadastros/produtos', label: 'Produtos', icon: Package },
  { to: '/cadastros/fornecedores', label: 'Fornecedores', icon: Building2 },
  { to: '/cadastros/colaboradores', label: 'Colaboradores', icon: Users },
];

/**
 * Layout autenticado: menu lateral fixo no desktop; no celular/tablet o menu vira uma gaveta
 * sobre o conteúdo (fecha ao navegar, com ESC ou ao tocar fora) — nunca empurra nem sobrepõe fluxos.
 */
export function AppLayout() {
  const [drawerOpen, setDrawerOpen] = useState(false);
  const location = useLocation();
  const navigate = useNavigate();
  const queryClient = useQueryClient();
  const user = useAuthStore((s) => s.user);
  const logout = useAuthStore((s) => s.logout);
  const menuButtonRef = useRef<HTMLButtonElement>(null);
  const mainRef = useRef<HTMLElement>(null);

  useEffect(() => {
    setDrawerOpen(false);
    mainRef.current?.focus({ preventScroll: true });
    window.scrollTo({ top: 0 });
  }, [location.pathname]);

  useEffect(() => {
    if (!drawerOpen) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') {
        setDrawerOpen(false);
        menuButtonRef.current?.focus();
      }
    };
    document.addEventListener('keydown', onKey);
    return () => document.removeEventListener('keydown', onKey);
  }, [drawerOpen]);

  function handleLogout() {
    logout('manual');
    queryClient.clear();
    navigate('/login', { replace: true });
  }

  const navigation = (
    <nav aria-label="Navegação principal" className={styles.nav}>
      <ul className={styles.navList}>
        {NAV.map(({ to, label, icon: Icon, end }) => (
          <li key={to}>
            <NavLink to={to} end={end} className={({ isActive }) => clsx(styles.navLink, isActive && styles.active)}>
              <Icon size={20} aria-hidden="true" />
              {label}
            </NavLink>
          </li>
        ))}
      </ul>
      <p className={styles.navGroup}>Cadastros</p>
      <ul className={styles.navList}>
        {CATALOG.map(({ to, label, icon: Icon }) => (
          <li key={to}>
            <NavLink to={to} className={({ isActive }) => clsx(styles.navLink, isActive && styles.active)}>
              <Icon size={20} aria-hidden="true" />
              {label}
            </NavLink>
          </li>
        ))}
      </ul>
    </nav>
  );

  return (
    <div className={styles.shell}>
      <a href="#conteudo" className={styles.skip}>
        Pular para o conteúdo
      </a>

      <aside className={clsx(styles.sidebar, drawerOpen && styles.sidebarOpen)} aria-label="Menu">
        <div className={styles.sidebarHeader}>
          <Logo inverse />
          <IconButton className={styles.closeDrawer} tone="inverse" label="Fechar menu" icon={<X size={22} />} onClick={() => setDrawerOpen(false)} />
        </div>
        {navigation}
        <div className={styles.userBox}>
          <div className={styles.userInfo}>
            <span className={styles.avatar} aria-hidden="true">
              {(user?.name ?? 'U').charAt(0).toUpperCase()}
            </span>
            <span className={styles.userName}>{user?.name ?? 'Usuário'}</span>
          </div>
          <IconButton tone="inverse" label="Sair" icon={<LogOut size={20} />} onClick={handleLogout} />
        </div>
      </aside>

      {drawerOpen && <div className={styles.backdrop} onClick={() => setDrawerOpen(false)} aria-hidden="true" />}

      <div className={styles.content}>
        <header className={styles.topbar}>
          <IconButton
            ref={menuButtonRef}
            label="Abrir menu"
            icon={<Menu size={22} />}
            onClick={() => setDrawerOpen(true)}
            aria-expanded={drawerOpen}
          />
          <Logo />
        </header>
        <main id="conteudo" ref={mainRef} tabIndex={-1} className={styles.main}>
          <Outlet />
        </main>
      </div>
    </div>
  );
}
