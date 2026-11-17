import { Badge, type BadgeTone } from '@/design-system';

export function StatusBadge<K extends string>({ map, value }: { map: Record<K, { label: string; tone: BadgeTone }>; value: K }) {
  const entry = map[value];
  return <Badge tone={entry?.tone ?? 'neutral'}>{entry?.label ?? value}</Badge>;
}
