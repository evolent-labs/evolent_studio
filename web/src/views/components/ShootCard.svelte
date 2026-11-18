<script lang="ts">
  import { shot, layerName, nameOf, LAYERS } from '../../stores';
  import Icon from './Icon.svelte';
</script>

{#if shot.shooting}
  {@const taking = shot.shooting}
  {@const step = layerName(taking.model, taking.layer, taking.steps) || LAYERS[taking.layer - 1]}
  <div class="shoot">
    {#key taking.layer}{#if taking.layer <= taking.steps}<i class="flash"></i>{/if}{/key}
    <div class="shootcard glass">
      <span class="lens"><Icon name="camera" /></span>
      <span class="shoottxt">
        <b>{taking.layer > taking.steps ? 'Putting the photo together' : 'Taking the photo'}</b>
        <span>{nameOf(taking.model) || taking.model}</span>
      </span>
      <span class="steps">
        {#each Array.from({ length: taking.steps }, (_, n) => n + 1) as n (n)}<i class:done={n < taking.layer} class:now={n === taking.layer}></i>{/each}
      </span>
      <span class="what">{taking.layer > taking.steps ? 'Almost done' : `${taking.layer} of ${taking.steps}, ${step}`}</span>
    </div>
  </div>
{/if}
