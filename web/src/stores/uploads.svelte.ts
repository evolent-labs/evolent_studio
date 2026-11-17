import { nui } from '../lib/nui';
import { convert, imageFor, layersFor, paint } from '../lib/photos';
import { clothes } from './clothes.svelte';
import { SWATCHES } from './defaults';
import { fleet } from './fleet.svelte';
import { props } from './props.svelte';
import { session } from './session.svelte';
import { keyOf, nameOf } from './subjects';
import type { ImageKind, Upload } from './types';

const STOPS = /key|webhook|Settings|busy|folder/i;

class Uploads {
  config = $state<Upload>({
    service: 'off',
    auto: false,
    format: 'webp',
    primary: SWATCHES[0],
    secondary: SWATCHES[2],
    hasToken: false,
  });
  progress = $state<{ done: number; total: number } | null>(null);
  error = $state('');

  get ready() {
    return this.config.service !== 'off' && this.config.hasToken;
  }

  get photos() {
    return [
      ...fleet.photos.map((photo) => ({ key: photo.id, url: photo.url, save: () => this.one(photo.id) })),
      ...props.photos.map((row) => ({ key: keyOf('prop', row.id), url: row.url, save: () => this.image('prop', row.id) })),
      ...clothes.photos.map((row) => ({ key: keyOf('clothing', row.id), url: row.url, save: () => this.image('clothing', row.id) })),
    ];
  }

  use(config: unknown) {
    if (config && typeof config === 'object') this.config = config as Upload;
  }

  set(patch: Partial<Upload>) {
    this.config = { ...this.config, ...patch };
    this.error = '';
    nui('uploadSettings', patch);
  }

  async one(id: string) {
    const vehicle = fleet.byId.get(id);
    if (!vehicle || vehicle.status !== 'ready') return 'No photo';

    const layers = await layersFor(id, vehicle.updatedAt);
    if (!layers) return 'The photo could not be read';

    const { primary, secondary, format } = this.config;
    const painted = await paint(`${id}:${vehicle.updatedAt ?? 0}`, layers, primary, secondary, format);
    const reply = await nui<{ ok: boolean; url?: string; error?: string }>(
      'upload',
      { model: id, image: painted.image },
      70000,
    );

    if (reply?.ok && reply.url) {
      vehicle.url = reply.url;
      return '';
    }

    this.error = `${vehicle.name}: ${reply?.error || 'could not be uploaded'}`;
    return reply?.error || 'failed';
  }

  async image(kind: ImageKind, name: string) {
    const row = (kind === 'prop' ? props : clothes).byId.get(name);
    if (!row || row.status !== 'ready') return 'No photo';

    const stored = await imageFor(kind, name, row.updatedAt);
    if (!stored) return 'The photo could not be read';

    const image = await convert(stored, this.config.format);
    const reply = await nui<{ ok: boolean; url?: string; error?: string }>('image:upload', { kind, name, image }, 70000);

    if (reply?.ok && reply.url) {
      row.url = reply.url;
      return '';
    }

    this.error = `${nameOf(keyOf(kind, name))}: ${reply?.error || 'could not be uploaded'}`;
    return reply?.error || 'failed';
  }

  async all(again: boolean) {
    if (this.progress) return;

    const list = this.photos.filter((photo) => again || !photo.url);
    this.progress = { done: 0, total: list.length };
    this.error = '';

    try {
      for (const photo of list) {
        if (!session.open) break;

        const why = await photo.save();
        if (why && STOPS.test(why)) break;

        this.progress = { done: this.progress.done + 1, total: list.length };
        if (this.config.service === 'discord') await new Promise((done) => setTimeout(done, 1500));
      }
    } finally {
      this.progress = null;
    }
  }
}

export const uploads = new Uploads();
