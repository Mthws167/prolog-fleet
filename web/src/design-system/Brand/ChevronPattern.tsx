/** Padrão gráfico decorativo da marca (chevrons empilhados e quadrados arredondados). */
export function ChevronPattern({ className }: { className?: string }) {
  return (
    <svg className={className} viewBox="0 0 240 240" aria-hidden="true" focusable="false">
      <g fill="none" strokeLinecap="round" strokeLinejoin="round">
        <rect x="16" y="16" width="96" height="96" rx="26" stroke="rgb(255 255 255 / 0.16)" strokeWidth="10" />
        <path d="M140 72 176 40l36 32" stroke="#00EFFF" strokeWidth="12" />
        <path d="M140 104 176 72l36 32" stroke="#00EFFF" strokeWidth="12" opacity="0.7" />
        <path d="M140 136 176 104l36 32" stroke="#00EFFF" strokeWidth="12" opacity="0.4" />
        <path d="M16 196c20-24 40-24 60 0s40 24 60 0 40-24 60 0" stroke="rgb(255 255 255 / 0.22)" strokeWidth="10" />
        <rect x="150" y="160" width="64" height="64" rx="18" fill="rgb(255 255 255 / 0.1)" />
      </g>
    </svg>
  );
}
