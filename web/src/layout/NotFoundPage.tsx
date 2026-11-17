import { Link } from 'react-router-dom';
import { EmptyState } from '@/design-system';

export default function NotFoundPage() {
  return (
    <EmptyState
      title="Página não encontrada"
      description="O endereço acessado não existe ou foi movido."
      action={<Link to="/">Voltar ao painel</Link>}
    />
  );
}
