<script lang="ts">
  import { session, queue, studio, go, TABS } from '../../stores';
  import Icon from './Icon.svelte';

  const left = $derived(queue.active ? queue.active.total - queue.active.done : 0);
</script>

<aside class="side">
  <div class="brand"><span class="wordmark">evolent<span>.studio</span></span></div>
  <nav class="menu">
    {#each TABS as tab (tab.id)}
      <button type="button" class:first={tab.first} aria-current={session.tab === tab.id && !session.closed} onclick={() => go(tab.id)}>
        <Icon name={tab.icon} />
        <span>{tab.label}</span>
        {#if tab.id === 'queue' && left > 0}<em class="live">{left}</em>{/if}
      </button>
    {/each}
  </nav>
  <nav class="menu sidefoot">
    <button type="button" class="exit" title="Close the menu (Esc)" onclick={() => studio.exit()}>
      <Icon name="close" />
      <span>Exit</span>
    </button>
  </nav>
</aside>
