<script lang="ts">
  import '../../styles/studio.css';
  import { shot, studio } from '../../stores';
  import Icon from '../components/Icon.svelte';
  import Actions from './Actions.svelte';
  import History from './History.svelte';
  import LayerProps from './LayerProps.svelte';
  import Layers from './Layers.svelte';
  import StylePicker from './StylePicker.svelte';

  let props: HTMLDivElement;

  $effect(() => {
    studio.layer;
    if (props) props.scrollTop = 0;
  });
</script>

<aside class="inspector glass">
  <header class="head">
    <div>
      <p class="eyebrow">Evolent Studio</p>
      <h1>Studio</h1>
    </div>
    <div class="tools">
      <History />
      <button type="button" class="x" aria-label="Close" title="Close the menu (Esc)" onclick={() => studio.exit()}><Icon name="close" /></button>
    </div>
  </header>
  <StylePicker />
  <Layers />
  <div class="props" class:locked={studio.locked} bind:this={props}>
    {#key studio.layer}
      <div class="fadein"><LayerProps /></div>
    {/key}
  </div>
  {#if shot.testError}<p class="testerr">{shot.testError}</p>{/if}
  <footer class="foot studio"><Actions /></footer>
</aside>
