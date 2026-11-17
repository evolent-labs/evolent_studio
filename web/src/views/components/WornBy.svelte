<script lang="ts">
  import { studio, WORN_BY } from '../../stores';

  let { wide = false }: { wide?: boolean } = $props();
</script>

<div class="seg" class:wide>
  {#each WORN_BY as [wornBy, label] (wornBy)}
    <button type="button" class:on={studio.settings.wornBy === wornBy} disabled={studio.locked} onclick={() => studio.change({ wornBy }, true)}>{label}</button>
  {/each}
  <button type="button" disabled title="Coming soon">Mannequin</button>
</div>
