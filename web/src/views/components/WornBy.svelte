<script lang="ts">
  import { studio, WORN_BY } from '../../stores';

  const SHIRT = 'M9.6 7.5 5.5 9.8l1.5 3.1L8.8 12v8.5h6.4V12l1.8.9 1.5-3.1-4.1-2.3a2.4 2.4 0 0 1-4.8 0z';
</script>

<div class="tiles">
  {#each WORN_BY as [wornBy, label] (wornBy)}
    <button type="button" class="tile" class:on={studio.settings.wornBy === wornBy} disabled={studio.locked}
      onclick={() => studio.change({ wornBy }, true)}>
      <span class="thumb worn">
        <svg class="s" viewBox="0 0 24 26">
          {#if wornBy === 'person'}
            <circle class="body" cx="12" cy="3.6" r="2.4"></circle>
            <path class="body" d="M6.2 13.6 5.4 18M17.8 13.6l.8 4.4M10.3 20.5v4M13.7 20.5v4"></path>
          {/if}
          <path class="piece" d={SHIRT}></path>
        </svg>
      </span>
      <span class="tname">{label}</span>
    </button>
  {/each}
</div>
