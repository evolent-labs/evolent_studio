<script lang="ts">
  import { session, studio } from '../../stores';
  import { hugs } from '../../lib/look';
  import Icon from './Icon.svelte';

  let { backdrop, inScene }: { backdrop: boolean; inScene: boolean } = $props();

  const inStudio = $derived(session.tab === 'studio');
</script>

<div class="hints">
  <span class="mouse chipglass"><Icon name="mouse" /></span>
  {#if studio.locked}
    <span class="hint chipglass">Photos are being taken, the studio stays as it is. Pause the queue to change it.</span>
  {:else if inScene}
    <span class="hint chipglass">Drag the {studio.word} to move it</span>
    <span class="hint chipglass">Right drag to turn it</span>
  {:else}
    <span class="hint chipglass">Drag to turn</span>
    <span class="hint chipglass">{backdrop ? `Scroll to size the ${studio.word}` : 'Scroll to zoom'}</span>
    {#if backdrop && !hugs(studio.settings.frame)}<span class="hint chipglass">Right drag to move the {studio.word}</span>{/if}
  {/if}
  {#if inStudio && !studio.locked}<span class="hint chipglass">Click a part to change it</span>{/if}
</div>
