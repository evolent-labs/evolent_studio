<script lang="ts">
  import { studio, ANGLES } from '../../stores';
</script>

<div class="anglebar">
  <div class="angles">
    {#each ANGLES as [key, label, rot, height] (key)}
      <button type="button" class="angle" class:on={studio.angle === key} onclick={() => studio.pickAngle(key, rot, height)}>{label}</button>
    {/each}
  </div>
</div>
