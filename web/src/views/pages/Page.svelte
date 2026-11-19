<script lang="ts">
  import '../../styles/studio.css';
  import '../../styles/pages.css';
  import { session, queue, TABS } from '../../stores';
  import { propCatalog, vehicleCatalog } from './catalog.svelte';
  import Icon from '../components/Icon.svelte';
  import Clothes from './Clothes.svelte';
  import Gallery from './Gallery.svelte';
  import List from './List.svelte';
  import QueuePage from './QueuePage.svelte';
  import Settings from './Settings.svelte';
  import Strip from './Strip.svelte';

  const title = $derived(TABS.find((tab) => tab.id === session.tab)?.label);
</script>

<main class="page">
  <header class="head">
    <h1>{title}</h1>
    <button type="button" class="x" aria-label="Hide the panel" title="Hide the panel" onclick={() => session.setClosed(true)}><Icon name="close" /></button>
  </header>
  {#if queue.state && session.tab !== 'queue'}<Strip />{/if}
  {#if session.block === 'noresource'}
    <div class="banner">
      <Icon name="warn" />
      <div>
        <b>Screenshot resource not running</b>
        <span>Start screencapture or screenshot-basic on the server, then open /evstudio again.</span>
      </div>
    </div>
  {/if}
  {#if session.tab === 'vehicles'}<List catalog={vehicleCatalog} />
  {:else if session.tab === 'props'}<List catalog={propCatalog} />
  {:else if session.tab === 'clothes'}<Clothes />
  {:else if session.tab === 'gallery'}<Gallery />
  {:else if session.tab === 'settings'}<Settings />
  {:else}<QueuePage />{/if}
</main>
