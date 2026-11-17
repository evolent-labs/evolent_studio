import { nui } from '../lib/nui';
import { queue } from './queue.svelte';
import { session } from './session.svelte';
import { keyOf } from './subjects';
import type { Picture, PictureFilter, Status } from './types';

class PropStore {
  list = $state<Picture[]>([]);
  loading = $state(true);
  filter = $state<PictureFilter>('all');
  search = $state('');
  sel = $state<Record<string, boolean>>({});
  addOpen = $state(false);
  addCode = $state('');
  addErr = $state('');

  byId = $derived(new Map(this.list.map((prop) => [prop.id, prop])));
  counts = $derived.by(() => {
    const tally = { all: this.list.length, missing: 0, ready: 0, failed: 0 };
    for (const prop of this.list) tally[prop.status]++;
    return tally;
  });
  selected = $derived(Object.keys(this.sel).filter((id) => this.sel[id]));
  photos = $derived(
    this.list.filter((prop) => prop.status === 'ready').sort((a, b) => (b.updatedAt || 0) - (a.updatedAt || 0)),
  );
  rows = $derived.by(() => {
    const term = this.search.trim().toLowerCase();

    return this.list.filter((prop) => {
      if (term && prop.id.indexOf(term) < 0) return false;

      const status = this.statusOf(prop);
      if (this.filter === 'missing') return status === 'missing' || status === 'queued' || status === 'shooting';
      if (this.filter === 'ready') return status === 'ready';
      if (this.filter === 'failed') return status === 'failed';
      return true;
    });
  });

  statusOf(prop: Picture): Status {
    const key = keyOf('prop', prop.id);
    if (queue.active?.current === key) return 'shooting';
    if (queue.queued.has(key)) return 'queued';
    return prop.status;
  }

  toggle(id: string) {
    this.sel[id] = !this.sel[id];
    nui('subject', { key: keyOf('prop', id) });
  }

  selectVisible(on: boolean) {
    for (const row of this.rows) this.sel[row.id] = on;
  }

  selectWhere(test: (prop: Picture) => boolean) {
    const sel: Record<string, boolean> = {};
    for (const prop of this.list) if (test(prop)) sel[prop.id] = true;
    this.sel = sel;
  }

  clearSel() {
    this.sel = {};
  }

  start() {
    const models = this.selected.map((id) => keyOf('prop', id));
    if (!models.length || session.block) return;

    this.sel = {};
    nui('start', { models });
  }

  async add() {
    const code = this.addCode.trim().toLowerCase();
    const reply = await nui<{ ok: boolean; error?: string; id?: string }>('prop:add', { model: code });
    if (!reply) return;

    if (!reply.ok || !reply.id) {
      this.addErr = reply.error || `${code} is not a prop model on this server.`;
      return;
    }

    if (!this.byId.has(reply.id)) {
      this.list.push({ id: reply.id, name: reply.id, status: 'missing', added: true });
      this.list.sort((a, b) => a.id.localeCompare(b.id));
    }

    this.sel[reply.id] = true;
    this.search = reply.id;
    this.addOpen = false;
    this.addCode = '';
    nui('subject', { key: keyOf('prop', reply.id) });
  }
}

export const props = new PropStore();
