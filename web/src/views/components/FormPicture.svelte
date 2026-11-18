<script lang="ts">
  import type { Gender } from '../../stores';
  import Icon from './Icon.svelte';

  const PICTURES = import.meta.glob<string>('../../assets/forms/*.webp', { eager: true, query: '?url', import: 'default' });

  let { form, gender, colour }: { form: string; gender: Gender; colour: string } = $props();

  const picture = $derived(PICTURES[`../../assets/forms/${gender}_${form}.webp`]);
  const isDark = $derived.by(() => {
    const packed = parseInt(colour.replace('#', ''), 16) || 0;
    return 0.2126 * ((packed >> 16) & 255) + 0.7152 * ((packed >> 8) & 255) + 0.0722 * (packed & 255) < 70;
  });
</script>

<span class="formpic" class:light={isDark}>
  {#if picture}
    <i style:--tint={colour} style:--pic="url({picture})"></i>
  {:else}
    <Icon name="shirt" />
  {/if}
</span>
