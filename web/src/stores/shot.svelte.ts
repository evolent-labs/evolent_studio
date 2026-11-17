import { nui } from '../lib/nui';
import { imageKb, layerKb, paint, type Layers } from '../lib/photos';
import { gallery } from './gallery.svelte';
import { session } from './session.svelte';
import type { ImageKind, Test } from './types';

function sizeOf(image: string) {
  return new Promise<{ w: number; h: number }>((resolve) => {
    const picture = new Image();
    picture.onload = () => resolve({ w: picture.width, h: picture.height });
    picture.onerror = () => resolve({ w: 0, h: 0 });
    picture.src = image;
  });
}

class Shot {
  test = $state<Test | null>(null);
  testing = $state(false);
  testError = $state('');
  shooting = $state<{ layer: number; steps: number; model: string; kind?: ImageKind } | null>(null);

  clear() {
    this.test = null;
    this.shooting = null;
    this.testing = false;
    this.testError = '';
  }

  async take() {
    if (session.block || this.testing) return;

    this.testing = true;

    try {
      this.testError = '';

      const reply = await nui<{ ok: boolean; layers?: Layers; image?: string; error?: string }>('test', {}, 60000);

      if (reply?.ok && reply.image) {
        const kb = imageKb(reply.image);
        const { w, h } = await sizeOf(reply.image);

        this.test = { image: reply.image, w, h, kb, big: kb > session.limitKb };
        return;
      }

      if (!reply?.ok || !reply.layers) {
        this.testError = reply?.error || 'The test shot did not work, try again.';
        return;
      }

      const kb = layerKb(reply.layers);
      const painted = await paint(`test:${Date.now()}`, reply.layers, gallery.primary, gallery.secondary);

      this.test = { image: painted.image, w: painted.width, h: painted.height, kb, big: kb > session.limitKb };
    } finally {
      this.testing = false;
    }
  }
}

export const shot = new Shot();
