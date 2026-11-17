import { nui } from '../lib/nui';
import { queue } from './queue.svelte';
import { session } from './session.svelte';
import { CATEGORIES, clothingName, keyOf } from './subjects';
import type { Category, Gender, Picture, Status } from './types';

export type Drawable = { drawable: number; textures: number; done: number; name: string };

class ClothesStore {
  list = $state<Picture[]>([]);
  loading = $state(true);
  gender = $state<Gender>('male');
  category = $state.raw<Category>(CATEGORIES[0]);
  drawables = $state(0);
  textures = $state<number[]>([]);
  counted = $state(false);
  counting = $state(false);
  countError = $state('');
  from = $state(0);
  to = $state(0);
  every = $state(false);
  search = $state('');
  sel = $state<Record<number, boolean>>({});
  #asked = 0;

  byId = $derived(new Map(this.list.map((piece) => [piece.id, piece])));
  photos = $derived(
    this.list.filter((piece) => piece.status === 'ready').sort((a, b) => (b.updatedAt || 0) - (a.updatedAt || 0)),
  );
  pieces = $derived.by(() => {
    const list: Drawable[] = [];

    for (let drawable = 0; drawable < this.drawables; drawable++) {
      const textures = this.textures[drawable] || 1;
      let done = 0;

      for (let texture = 0; texture < textures; texture++) {
        if (this.byId.get(this.nameOf(drawable, texture))?.status === 'ready') done++;
      }

      list.push({ drawable, textures, done, name: this.nameOf(drawable, 0) });
    }

    return list;
  });
  rows = $derived.by(() => {
    const term = this.search.trim();
    return term ? this.pieces.filter((piece) => String(piece.drawable).startsWith(term)) : this.pieces;
  });
  selected = $derived(
    Object.keys(this.sel)
      .map(Number)
      .filter((drawable) => this.sel[drawable] && drawable < this.drawables),
  );
  jobs = $derived(this.selected.flatMap((drawable) => this.keysOf(drawable)));

  nameOf(drawable: number, texture: number) {
    const { slot, isProp } = this.category;
    return clothingName({ gender: this.gender, isProp, slot, drawable, texture });
  }

  keysOf(drawable: number) {
    const textures = this.every ? this.textures[drawable] || 1 : 1;
    return Array.from({ length: textures }, (_, texture) => keyOf('clothing', this.nameOf(drawable, texture)));
  }

  statusOf(piece: Drawable): Status {
    const keys = this.keysOf(piece.drawable);
    if (keys.some((key) => queue.active?.current === key)) return 'shooting';
    if (keys.some((key) => queue.queued.has(key))) return 'queued';

    const wanted = this.every ? piece.textures : 1;
    const done = this.every ? piece.done : this.byId.get(piece.name)?.status === 'ready' ? 1 : 0;
    if (done >= wanted) return 'ready';

    const names = keys.map((key) => key.slice(key.indexOf(':') + 1));
    return names.some((name) => this.byId.get(name)?.status === 'failed') ? 'failed' : 'missing';
  }

  errorOf(piece: Drawable) {
    const names = this.keysOf(piece.drawable).map((key) => key.slice(key.indexOf(':') + 1));
    return names.map((name) => this.byId.get(name)?.error).find(Boolean) || '';
  }

  async count() {
    const asked = ++this.#asked;
    const { slot, isProp } = this.category;

    this.counting = true;
    this.countError = '';

    const reply = await nui<{ ok: boolean; drawables?: number; textures?: number[] }>(
      'clothes:count',
      { gender: this.gender, slot, isProp },
      30000,
    );

    if (asked !== this.#asked) return;

    this.counting = false;
    this.counted = true;
    this.sel = {};

    if (!reply?.ok) {
      this.drawables = 0;
      this.textures = [];
      this.countError = 'The game did not say how many pieces this category has.';
      return;
    }

    this.drawables = reply.drawables || 0;
    this.textures = Array.isArray(reply.textures) ? reply.textures : [];
    this.from = 0;
    this.to = Math.max(0, this.drawables - 1);
  }

  pick(gender: Gender, category: Category) {
    if (gender === this.gender && category === this.category && this.counted) return;

    this.gender = gender;
    this.category = category;
    this.count();
  }

  show(drawable: number, texture = 0) {
    nui('subject', { key: keyOf('clothing', this.nameOf(drawable, texture)) });
  }

  toggle(drawable: number) {
    this.sel[drawable] = !this.sel[drawable];
    this.show(drawable);
  }

  selectRange() {
    const low = Math.max(0, Math.min(this.from, this.to));
    const high = Math.min(this.drawables - 1, Math.max(this.from, this.to));
    const sel: Record<number, boolean> = {};

    for (let drawable = low; drawable <= high; drawable++) sel[drawable] = true;
    this.sel = sel;
  }

  selectVisible(on: boolean) {
    for (const row of this.rows) this.sel[row.drawable] = on;
  }

  clearSel() {
    this.sel = {};
  }

  start() {
    const models = this.jobs;
    if (!models.length || session.block) return;

    this.sel = {};
    nui('start', { models });
  }
}

export const clothes = new ClothesStore();
