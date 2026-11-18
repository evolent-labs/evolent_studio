import { gallery } from './gallery.svelte';
import { session } from './session.svelte';
import type { Tab } from './types';

export const TABS: { id: Tab; label: string; icon: string; first?: boolean }[] = [
  { id: 'vehicles', label: 'Vehicles', icon: 'car' },
  { id: 'props', label: 'Props', icon: 'box' },
  { id: 'clothes', label: 'Clothes', icon: 'shirt' },
  { id: 'studio', label: 'Studio', icon: 'camera', first: true },
  { id: 'gallery', label: 'Gallery', icon: 'grid', first: true },
  { id: 'queue', label: 'Queue', icon: 'list' },
  { id: 'settings', label: 'Settings', icon: 'gear', first: true },
];

export function go(tab: Tab) {
  const closed = session.tab === tab ? !session.closed : false;
  if (tab !== 'gallery') gallery.detail = null;
  session.tab = tab;
  session.setClosed(closed);
}
