<script lang="ts">
  import { studio, PERSON_PARTS, partsFor, type PersonPart } from '../../stores';

  let { slot, isProp }: { slot: number; isProp: boolean } = $props();

  const parts = $derived(PERSON_PARTS.filter(([id]) => partsFor(slot, isProp).includes(id)));

  function flip(id: PersonPart) {
    studio.change({ [id]: studio.settings[id] === 'on' ? 'off' : 'on' }, true);
  }
</script>

{#if parts.length}
  <div class="switches">
    {#each parts as [id, label] (id)}
      {@const on = studio.settings[id] === 'on'}
      <button type="button" class="switch" class:on role="switch" aria-checked={on} disabled={studio.locked} onclick={() => flip(id)}>
        <span class="knob"></span>
        <span>{label}</span>
      </button>
    {/each}
  </div>
{/if}
