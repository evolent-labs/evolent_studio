<script lang="ts">
  import Icon from '../components/Icon.svelte';

  let { w, h, dashed = false, subject = '' }: { w: number; h: number; dashed?: boolean; subject?: string } = $props();

  const scale = $derived(Math.min(30 / w, 22 / h));
  const wide = $derived(w * scale);
  const tall = $derived(h * scale);
</script>

<span class="shapeicon">
  <svg class="s" viewBox="0 0 36 28">
    <rect class:dashed x={18 - wide / 2} y={14 - tall / 2} width={wide} height={tall} rx="2.5"></rect>
  </svg>
  {#if subject}<Icon name={subject} />{/if}
</span>
