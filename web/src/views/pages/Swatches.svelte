<script lang="ts">
  import { SWATCHES } from '../../stores';

  let { label, value, onpick }: { label: string; value: string; onpick: (hex: string) => void } = $props();
</script>

<div class="pg-swatches">
  <span>{label}</span>
  <div>
    {#each SWATCHES as hex (hex)}
      <button type="button" aria-label="{label} {hex}" class:on={value === hex} style:background={hex} onclick={() => onpick(hex)}></button>
    {/each}
  </div>
</div>
