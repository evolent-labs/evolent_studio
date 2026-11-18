<script lang="ts">
  import { session, studio, MANNEQUIN_NOTES, WORN_BY } from '../../stores';

  const SHIRT = 'M10 8.5 6.5 10.5l1.2 2.6L9 12.5v7h6v-7l1.3.6 1.2-2.6L14 8.5a2 2 0 0 1-4 0z';
</script>

<div class="tiles">
  {#each WORN_BY as [wornBy, label] (wornBy)}
    {@const note = wornBy === 'mannequin' ? MANNEQUIN_NOTES[session.mannequin.status] : ''}
    <button type="button" class="tile" class:on={studio.settings.wornBy === wornBy} disabled={studio.locked || !!note} title={note || undefined}
      onclick={() => studio.change({ wornBy }, true)}>
      <span class="thumb worn">
        <svg class="s" viewBox="0 0 24 24">
          {#if wornBy === 'person'}
            <circle class="body" cx="12" cy="4.6" r="2.4"></circle>
            <path class="body" d="M7.6 13.4 7 17M16.4 13.4 17 17M10.4 19.5V23M13.6 19.5V23"></path>
          {:else if wornBy === 'mannequin'}
            <path class="body" d="M10.8 8.4V6.2h2.4v2.2M12 19.5v3M9 22.5h6"></path>
          {/if}
          <path class="piece" d={SHIRT}></path>
        </svg>
      </span>
      <span class="tname">{label}</span>
    </button>
  {/each}
</div>
