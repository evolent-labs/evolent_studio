<script lang="ts">
  import { studio, WORN_BY } from '../../stores';

  const BUST = 'M11.5 41v-8.6c0-5 3.6-9.2 8.6-10.1L24 26l3.9-3.7c5 .9 8.6 5.1 8.6 10.1V41z';
  const COLLAR = 'M20.1 22.3 24 29.5l3.9-7.2';
  const SHIRT = 'M18.6 15.5 10 19l2.6 6.4 3.6-1.5V40h15.6V23.9l3.6 1.5L38 19l-8.6-3.5c-.7 2.5-2.9 3.9-5.4 3.9s-4.7-1.4-5.4-3.9z';
  const HOOK = 'M24 13.4v-1.5a2.1 2.1 0 1 0-2.1-2.1M24 13.4 11.4 18.6M24 13.4l12.6 5.2';
</script>

<div class="tiles">
  {#each WORN_BY as [wornBy, label] (wornBy)}
    <button type="button" class="tile" class:on={studio.settings.wornBy === wornBy} disabled={studio.locked}
      onclick={() => studio.change({ wornBy }, true)}>
      <span class="thumb worn">
        <svg class="s" viewBox="0 0 48 48" aria-hidden="true">
          {#if wornBy === 'person'}
            <circle class="body" cx="24" cy="12.6" r="5.8"></circle>
            <path class="piece" d={BUST}></path>
            <path class="line" d={COLLAR}></path>
          {:else}
            <path class="line" d={HOOK}></path>
            <path class="piece" d={SHIRT}></path>
          {/if}
        </svg>
      </span>
      <span class="tname">{label}</span>
    </button>
  {/each}
</div>
