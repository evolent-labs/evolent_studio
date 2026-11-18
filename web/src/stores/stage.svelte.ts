import { session } from './session.svelte';

const SIDEBAR = 236;
const PAGE = 604;
const INSPECTOR = 344;

class Stage {
  screenWidth = $state(typeof innerWidth === 'number' ? innerWidth : 1920);
  screenHeight = $state(typeof innerHeight === 'number' ? innerHeight : 1080);

  zoom = $derived(Math.max(0.85, this.screenHeight / 1080));
  width = $derived(this.screenWidth / this.zoom);
  height = $derived(this.screenHeight / this.zoom);
  inStudio = $derived(session.tab === 'studio' && !session.closed);
  left = $derived(session.closed || this.inStudio ? SIDEBAR : SIDEBAR + PAGE);
  right = $derived(this.inStudio ? this.width - INSPECTOR : this.width);
  centre = $derived((this.left + this.right) / 2);
  area = $derived.by(() => {
    const head = this.inStudio ? 64 : 56;
    const foot = this.inStudio ? 88 : 84;

    return {
      x: (this.left + 16) * this.zoom,
      y: head * this.zoom,
      w: Math.max(2, this.right - this.left - 32) * this.zoom,
      h: Math.max(2, this.height - head - foot) * this.zoom,
    };
  });
  vars = $derived(`--stage-x:${this.left}px;--stage-w:${this.right - this.left}px`);
}

export const stage = new Stage();
