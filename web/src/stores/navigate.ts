import { clothes } from './clothes.svelte';
import { fleet } from './fleet.svelte';
import { gallery } from './gallery.svelte';
import { props } from './props.svelte';
import { session } from './session.svelte';
import { studio } from './studio.svelte';
import { keyOf } from './subjects';
import type { SubjectKind, Tab } from './types';

export const TABS: { id: Tab; label: string; icon: string }[] = [
  { id: 'vehicles', label: 'Vehicles', icon: 'car' },
  { id: 'props', label: 'Props', icon: 'box' },
  { id: 'clothes', label: 'Clothes', icon: 'shirt' },
  { id: 'studio', label: 'Studio', icon: 'camera' },
  { id: 'gallery', label: 'Gallery', icon: 'grid' },
  { id: 'queue', label: 'Queue', icon: 'list' },
  { id: 'settings', label: 'Settings', icon: 'gear' },
];

const KIND_OF_TAB: Partial<Record<Tab, SubjectKind>> = { vehicles: 'vehicle', props: 'prop', clothes: 'clothing' };
const last: Partial<Record<SubjectKind, string>> = {};

function follow(tab: Tab) {
  const kind = KIND_OF_TAB[tab];
  if (studio.name || studio.model) last[studio.kind] = studio.kind === 'vehicle' ? studio.model : studio.name;
  if (!kind || kind === studio.kind || studio.locked) return;

  if (kind === 'vehicle') {
    const id = last.vehicle || studio.model || fleet.list[0]?.id;
    if (id) studio.showCar(id);
  } else if (kind === 'prop') {
    const id = last.prop || props.list[0]?.id;
    if (id) studio.show(keyOf('prop', id));
  } else {
    studio.show(keyOf('clothing', last.clothing || clothes.nameOf(0, 0)));
  }
}

export function go(tab: Tab) {
  const closed = session.tab === tab ? !session.closed : false;
  if (tab !== 'gallery') gallery.detail = null;
  follow(tab);
  session.tab = tab;
  session.setClosed(closed);
}
