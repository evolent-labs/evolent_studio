<script lang="ts">
  import { untrack } from 'svelte';
  import { session, clothes, studio, parseClothing, GENDERS, WORN_BY, type Category, type Picture } from '../../stores';
  import { categoryKey, clothesView } from './pieces.svelte';
  import { Windowed } from './windowed.svelte';
  import Icon from '../components/Icon.svelte';
  import Thumb from './Thumb.svelte';
  import Empty from './Empty.svelte';
  import Foot from './Foot.svelte';
  import Skeleton from './Skeleton.svelte';
  import Tile from './Tile.svelte';

  let open = $state(false);

  const win = new Windowed(
    181,
    () => clothesView.rows.length,
    () => 3,
  );

  $effect(() => {
    if (session.open && !clothes.counted && !clothes.counting) untrack(() => clothes.count());
  });

  const samples = $derived.by(() => {
    const found: Record<string, Picture> = {};

    for (const piece of clothes.photos) {
      const parsed = parseClothing(piece.id);
      if (!parsed || parsed.gender !== clothes.gender) continue;

      const key = `${parsed.isProp}:${parsed.slot}`;
      if (!found[key]) found[key] = piece;
    }

    return found;
  });
  const empty = $derived(clothesView.empty);

  function openCategory(category: Category) {
    clothes.pick(clothes.gender, category);
    open = true;
    win.top = 0;
  }
</script>

{#snippet gender()}
  <div class="seg pg-gender">
    {#each GENDERS as [id, label] (id)}
      <button type="button" class:on={clothes.gender === id} onclick={() => clothes.pick(id, clothes.category)}>{label}</button>
    {/each}
  </div>
{/snippet}

{#if !open}
  <div class="pg-body">
    <div class="pg-lead">
      <div class="pg-titles">
        <b>Categories</b>
        <span>Pick a category to see its pieces. The number is how many are photographed.</span>
      </div>
      {@render gender()}
    </div>
    <div class="pg-scroll">
      <div class="pg-grid four">
        {#each clothesView.categories as category (categoryKey(category))}
          {@const sample = samples[categoryKey(category)]}
          {@const done = clothesView.countOf(category)}
          <button type="button" class="pg-tile pg-cat" class:on={clothes.category === category} onclick={() => openCategory(category)}>
            <span class="pg-well">
              <Thumb kind="clothing" name={sample?.id || ''} version={sample?.updatedAt} ready={!!sample} />
            </span>
            <span class="pg-thead"><span class="pg-tname">{category.label}</span></span>
            <span class="pg-tsub"><span class="pg-tnote">{clothes.loading ? '' : done ? `${done} photographed` : 'None photographed'}</span></span>
          </button>
        {/each}
      </div>
    </div>
  </div>
{:else}
  <div class="pg-body">
    <div class="pg-lead">
      <button type="button" class="second pg-back" onclick={() => (open = false)}><Icon name="back" /><span>Categories</span></button>
      <div class="pg-titles">
        <b>{clothes.category.label}</b>
        <span>{clothesView.info}</span>
      </div>
      {@render gender()}
    </div>
    <div class="pg-card pg-options pg-top pg-groups">
      <div class="pg-group">
        <span class="pg-glabel">Pieces</span>
        <div class="pg-range">
          <input type="number" class="pg-input" min="0" max={clothesView.last} aria-label="From" value={clothes.from} onchange={(e) => clothesView.typeRange('from', e)} />
          <em>to</em>
          <input type="number" class="pg-input" min="0" max={clothesView.last} aria-label="To" value={clothes.to} onchange={(e) => clothesView.typeRange('to', e)} />
          <button type="button" class="second" disabled={!clothes.drawables} onclick={() => clothes.selectRange()}>Select</button>
        </div>
      </div>
      <div class="pg-group">
        <span class="pg-glabel">Textures</span>
        <div class="seg">
          <button type="button" class:on={!clothes.every} onclick={() => (clothes.every = false)}>First</button>
          <button type="button" class:on={clothes.every} onclick={() => (clothes.every = true)}>All</button>
        </div>
      </div>
      <div class="pg-group">
        <span class="pg-glabel">Worn by</span>
        <div class="seg">
          {#each WORN_BY as [id, label] (id)}
            <button type="button" class:on={studio.settings.wornBy === id} disabled={studio.locked} onclick={() => studio.change({ wornBy: id }, true)}>{label}</button>
          {/each}
        </div>
      </div>
      {#if studio.settings.wornBy === 'person' && !clothesView.onHead}
        <div class="pg-group">
          <span class="pg-glabel">Head</span>
          <div class="seg">
            <button type="button" class:on={studio.settings.personHead !== 'on'} disabled={studio.locked} onclick={() => studio.change({ personHead: 'off' }, true)}>Hidden</button>
            <button type="button" class:on={studio.settings.personHead === 'on'} disabled={studio.locked} onclick={() => studio.change({ personHead: 'on' }, true)}>Shown</button>
          </div>
        </div>
      {/if}
      <button type="button" class="second pg-small pg-look" title="Opens the Clothes layer of the Studio" onclick={() => clothesView.openLayer()}>
        <Icon name="camera" /><span>Person look</span>
      </button>
    </div>
    <div class="pg-filters tall">
      <div class="search">
        <Icon name="search" />
        <input type="text" inputmode="numeric" placeholder="Search a drawable number" bind:value={clothes.search} />
      </div>
      <button type="button" class="pg-visible" onclick={() => clothes.selectVisible(!clothesView.allChecked)}>
        <span class="box" class:on={clothesView.allChecked}>{#if clothesView.allChecked}<Icon name="check" />{/if}</span>
        <span>{clothes.search ? 'Select found' : 'Select all'}</span>
      </button>
    </div>
    <div class="pg-scroll" bind:clientHeight={win.height} onscroll={win.scroll}>
      {#if clothes.counting}
        <Skeleton text="Reading the pieces in game" />
      {:else if empty}
        <Empty title={empty.title} text={empty.text} action={empty.action} run={empty.run} />
      {:else}
        <div style="height:{win.before}px"></div>
        <div class="pg-grid">
          {#each clothesView.rows.slice(win.from, win.to) as row (row.drawable)}
            <Tile
              kind="clothing"
              name={row.name}
              version={row.updatedAt}
              ready={row.ready}
              status={row.status}
              error={row.error}
              on={clothesView.isOn(row.drawable)}
              title={row.title}
              code={row.name}
              note={row.note}
              beside
              onclick={() => clothes.toggle(row.drawable)}
            />
          {/each}
        </div>
        <div style="height:{win.after}px"></div>
      {/if}
    </div>
  </div>
{/if}
<Foot count={clothesView.count} cta={clothesView.cta} disabled={clothesView.disabled} onclear={() => clothes.clearSel()} onstart={() => clothes.start()} />
