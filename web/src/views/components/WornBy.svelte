<script lang="ts">
  import { studio, WORN_BY } from '../../stores';

  const WORN_SHIRT = 'M20.4 16.6c.9 2.2 6.3 2.2 7.2 0l6.2 2.6 3.1 6.7-4.2 2-1.7-3V36H17V24.9l-1.7 3-4.2-2 3.1-6.7z';
  const LOOSE_SHIRT = 'M19.2 8.6c1.2 3 8.4 3 9.6 0l8.4 3.5 4.2 9-5.6 2.7-2.3-4V34H14.5V19.8l-2.3 4-5.6-2.7 4.2-9z';
</script>

<div class="tiles">
  {#each WORN_BY as [wornBy, label] (wornBy)}
    <button type="button" class="tile" class:on={studio.settings.wornBy === wornBy} disabled={studio.locked}
      onclick={() => studio.change({ wornBy }, true)}>
      <span class="thumb worn">
        <svg class="s" viewBox="0 0 48 48" aria-hidden="true">
          {#if wornBy === 'person'}
            <circle class="body" cx="24" cy="9.6" r="4.6"></circle>
            <rect class="body" x="11.3" y="25.4" width="4" height="10.6" rx="2" transform="rotate(6 13.3 25.4)"></rect>
            <rect class="body" x="32.7" y="25.4" width="4" height="10.6" rx="2" transform="rotate(-6 34.7 25.4)"></rect>
            <rect class="body" x="18.4" y="34.5" width="4.6" height="11" rx="2.3"></rect>
            <rect class="body" x="25" y="34.5" width="4.6" height="11" rx="2.3"></rect>
            <path class="piece" d={WORN_SHIRT}></path>
          {:else}
            <ellipse class="shade" cx="24" cy="42.5" rx="11" ry="2.2"></ellipse>
            <path class="piece" d={LOOSE_SHIRT}></path>
          {/if}
        </svg>
      </span>
      <span class="tname">{label}</span>
    </button>
  {/each}
</div>
