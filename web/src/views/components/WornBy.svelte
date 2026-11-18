<script lang="ts">
  import { session, studio, WORN_BY } from '../../stores';

  let { wide = false }: { wide?: boolean } = $props();
</script>

<div class="seg" class:wide>
  {#each WORN_BY as [wornBy, label] (wornBy)}
    {@const missing = wornBy === 'mannequin' && !session.mannequin}
    <button
      type="button"
      class:on={studio.settings.wornBy === wornBy}
      disabled={studio.locked || missing}
      title={missing ? 'Start evolent_studio_mannequin on the server to use it' : undefined}
      onclick={() => studio.change({ wornBy }, true)}>{label}</button
    >
  {/each}
</div>
