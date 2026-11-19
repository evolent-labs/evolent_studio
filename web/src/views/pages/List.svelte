<script lang="ts">
  import type { AnyCatalog } from './catalog.svelte';
  import { Windowed } from './windowed.svelte';
  import Icon from '../components/Icon.svelte';
  import Empty from './Empty.svelte';
  import Foot from './Foot.svelte';
  import Skeleton from './Skeleton.svelte';
  import Tabs from './Tabs.svelte';
  import Tile from './Tile.svelte';

  let { catalog }: { catalog: AnyCatalog } = $props();

  const win = new Windowed(
    181,
    () => catalog.rows.length,
    () => 3,
  );
  const tabs = $derived(
    catalog.filters.map(([id, label]) => ({
      id,
      label,
      count: catalog.loading ? '' : catalog.counts[id],
      red: id === 'failed' && catalog.counts.failed > 0,
    })),
  );
  const empty = $derived(catalog.empty);
  const isVehicle = $derived(catalog.kind === 'vehicle');
</script>

<div class="pg-body">
  <div class="pg-toolbar">
    <div class="search">
      <Icon name="search" />
      <input type="text" placeholder={catalog.words.search} bind:value={catalog.search} />
    </div>
    <button type="button" class="second" onclick={() => catalog.selectMissing()}>Select all missing</button>
    <button type="button" class="second" class:pg-pressed={catalog.addOpen} onclick={() => catalog.toggleAdd()}>
      <Icon name="plus" /><span>{catalog.words.add}</span>
    </button>
  </div>
  {#if catalog.addOpen}
    <div class="pg-card pg-add">
      <span>{catalog.words.addTitle}</span>
      <div class="pg-addline">
        <input type="text" class="pg-input" placeholder={catalog.words.addHint} class:err={!!catalog.addErr} bind:value={catalog.addCode}
          oninput={() => (catalog.addErr = '')} onkeydown={(e) => e.key === 'Enter' && catalog.add()} />
        <button type="button" class="pg-addgo accent" onclick={() => catalog.add()}>Add</button>
      </div>
      {#if catalog.addErr}<span class="pg-adderr">{catalog.addErr}</span>{/if}
    </div>
  {/if}
  {#if catalog.firstRun}
    <div class="pg-card pg-first">
      <div>
        <b>Photograph each model once</b>
        <p>Three shots on a green screen. The garage app then shows every car in its owner's colours.</p>
      </div>
      <button type="button" class="second" onclick={() => catalog.selectOwned()}>Select {catalog.counts.owned} owned</button>
    </div>
  {/if}
  <div class="pg-filters">
    <Tabs options={tabs} value={catalog.filter} onpick={(id) => (catalog.filter = id)} />
    <button type="button" class="pg-visible" onclick={() => catalog.selectVisible(!catalog.allChecked)}>
      <span class="box" class:on={catalog.allChecked}>{#if catalog.allChecked}<Icon name="check" />{/if}</span>
      <span>Select visible</span>
    </button>
  </div>
  <div class="pg-scroll" bind:clientHeight={win.height} onscroll={win.scroll}>
    {#if catalog.loading}
      <Skeleton text={catalog.words.loading} />
    {:else if empty}
      <Empty title={empty.title} text={empty.text} action={empty.action} run={empty.run} />
    {:else}
      <div style="height:{win.before}px"></div>
      <div class="pg-grid">
        {#each catalog.rows.slice(win.from, win.to) as row (row.id)}
          <Tile
            kind={catalog.kind}
            name={row.id}
            version={row.updatedAt}
            ready={!!row.updatedAt}
            status={row.status}
            error={row.error}
            on={catalog.isOn(row.id)}
            title={row.name}
            code={isVehicle ? row.id : ''}
            note={isVehicle || !row.sizeKb ? row.note : `${row.note}, ${row.sizeKb} KB`}
            mono={!isVehicle}
            onclick={() => catalog.toggle(row.id)}
          />
        {/each}
      </div>
      <div style="height:{win.after}px"></div>
    {/if}
  </div>
</div>
<Foot count={catalog.count} cta={catalog.cta} disabled={catalog.disabled} onclear={() => catalog.clear()} onstart={() => catalog.start()} />
