import {
  bodyPartOf,
  clothes,
  formFor,
  formKey,
  formName,
  go,
  parseClothing,
  queue,
  session,
  studio,
  CATEGORIES,
  WORN_BY,
  type Category,
  type Status,
} from '../../stores';
import type { EmptyState } from './catalog.svelte';

export type PieceRow = {
  drawable: number;
  title: string;
  name: string;
  textures: number;
  done: number;
  note: string;
  error: string;
  status: Status;
  ready: boolean;
  updatedAt?: number;
};

export const categoryKey = (category: Category) => `${category.isProp}:${category.slot}`;

class ClothesView {
  photographed = $derived.by(() => {
    const tally: Record<string, number> = {};

    for (const piece of clothes.list) {
      const found = piece.status === 'ready' ? parseClothing(piece.id) : null;
      if (!found || found.gender !== clothes.gender) continue;

      const key = `${found.isProp}:${found.slot}`;
      tally[key] = (tally[key] || 0) + 1;
    }

    return tally;
  });

  rows = $derived(
    clothes.rows.map((piece): PieceRow => {
      const status = clothes.statusOf(piece);
      const first = clothes.byId.get(piece.name);

      return {
        drawable: piece.drawable,
        title: `${clothes.category.label} ${piece.drawable}`,
        name: piece.name,
        textures: piece.textures,
        done: piece.done,
        note: piece.done
          ? `${piece.done} of ${piece.textures} photographed`
          : piece.textures === 1
            ? '1 texture'
            : `${piece.textures} textures`,
        error: status === 'failed' ? clothes.errorOf(piece) : '',
        status,
        ready: first?.status === 'ready',
        updatedAt: first?.updatedAt,
      };
    }),
  );

  textureTotal = $derived(clothes.textures.reduce((sum, textures) => sum + textures, 0));
  wornBy = $derived(WORN_BY.find(([id]) => id === studio.settings.wornBy)?.[1] || '');
  form = $derived.by(() => {
    if (studio.settings.wornBy !== 'mannequin') return '';

    const part = bodyPartOf(clothes.category.isProp, clothes.category.slot);
    const picked = formFor(studio.settings[formKey(clothes.gender)], part).form;
    return picked ? formName(picked.id) : '';
  });

  get categories() {
    return CATEGORIES;
  }

  get info() {
    return clothes.counting
      ? 'Reading the pieces in game'
      : `${clothes.drawables} drawables and ${this.textureTotal} textures in game`;
  }

  get last() {
    return Math.max(0, clothes.drawables - 1);
  }

  get count() {
    return clothes.selected.length;
  }

  get jobs() {
    return clothes.jobs.length;
  }

  get allChecked() {
    return clothes.rows.length > 0 && clothes.rows.every((row) => clothes.sel[row.drawable]);
  }

  get disabled() {
    return this.jobs === 0 || !!session.block;
  }

  get cta() {
    if (this.jobs === 0) return 'Select pieces to photograph';

    const what = this.jobs === 1 ? '1 picture' : `${this.jobs} pictures`;
    return queue.active ? `Add ${what} to queue` : `Photograph ${what}`;
  }

  get empty(): EmptyState | null {
    if (clothes.counting || clothes.rows.length) return null;

    if (clothes.countError) {
      return {
        title: 'The pieces could not be read',
        text: `${clothes.countError} Try again in a moment.`,
        action: 'Try again',
        run: () => clothes.count(),
      };
    }

    if (clothes.drawables > 0) {
      return {
        title: `No drawable starts with "${clothes.search}"`,
        text: `Drawables are numbered from 0 to ${clothes.drawables - 1} in this category.`,
        action: 'Show all',
        run: () => (clothes.search = ''),
      };
    }

    return {
      title: 'Nothing in this category',
      text: `The game has no ${clothes.category.label.toLowerCase()} for this gender.`,
    };
  }

  countOf(category: Category) {
    return this.photographed[categoryKey(category)] || 0;
  }

  isOn(drawable: number) {
    return !!clothes.sel[drawable];
  }

  openLayer() {
    if (studio.kind !== 'clothing') clothes.show(clothes.rows[0]?.drawable || 0);
    studio.layer = 'car';
    go('studio');
  }

  typeRange(side: 'from' | 'to', event: Event) {
    const input = event.currentTarget as HTMLInputElement;
    const value = Math.max(0, Math.min(this.last, Math.round(+input.value || 0)));

    clothes[side] = value;
    input.value = String(value);
  }
}

export const clothesView = new ClothesView();
