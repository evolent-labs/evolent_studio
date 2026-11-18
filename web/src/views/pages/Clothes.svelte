<script lang="ts">
  import { untrack } from 'svelte';
  import '../../styles/vehicles.css';
  import '../../styles/studio.css';
  import {
    session,
    queue,
    clothes,
    studio,
    go,
    bodyPartOf,
    formFor,
    formKey,
    formName,
    CATEGORIES,
    GENDERS,
    WORN_BY,
    parseClothing,
    type Status,
  } from '../../stores';
  import Icon from '../components/Icon.svelte';

  const LABEL: Record<Status, string> = {
    ready: 'Ready',
    missing: 'Missing',
    failed: 'Failed',
    queued: 'Queued',
    shooting: 'Shooting',
  };
  const SKELETON = [70, 52, 64, 46, 58, 40];

  const PITCH = 54;
  let scrollTop = $state(0);
  let viewHeight = $state(600);
  const first = $derived(Math.max(0, Math.floor(scrollTop / PITCH) - 4));
  const last = $derived(Math.min(clothes.rows.length, Math.ceil((scrollTop + viewHeight) / PITCH) + 4));

  $effect(() => {
    if (session.open && !clothes.counted && !clothes.counting) untrack(() => clothes.count());
  });

  const photographed = $derived.by(() => {
    const tally: Record<string, number> = {};

    for (const piece of clothes.list) {
      const found = piece.status === 'ready' ? parseClothing(piece.id) : null;
      if (!found || found.gender !== clothes.gender) continue;

      const key = `${found.isProp}:${found.slot}`;
      tally[key] = (tally[key] || 0) + 1;
    }

    return tally;
  });

  const allChecked = $derived(clothes.rows.length > 0 && clothes.rows.every((row) => clothes.sel[row.drawable]));
  const count = $derived(clothes.selected.length);
  const jobs = $derived(clothes.jobs.length);
  const disabled = $derived(jobs === 0 || !!session.block);
  const cta = $derived.by(() => {
    if (jobs === 0) return 'Select pieces to photograph';
    const what = jobs === 1 ? '1 picture' : `${jobs} pictures`;
    return queue.active ? `Add ${what} to queue` : `Photograph ${what}`;
  });
  const noResults = $derived(!clothes.counting && clothes.drawables > 0 && clothes.rows.length === 0);
  const textureTotal = $derived(clothes.textures.reduce((sum, textures) => sum + textures, 0));

  function textures(piece: { textures: number; done: number }) {
    if (piece.done) return `${piece.done} of ${piece.textures} photographed`;
    return piece.textures === 1 ? '1 texture' : `${piece.textures} textures`;
  }

  const wornBy = $derived(WORN_BY.find(([id]) => id === studio.settings.wornBy)?.[1]);
  const form = $derived.by(() => {
    if (studio.settings.wornBy !== 'mannequin') return '';

    const part = bodyPartOf(clothes.category.isProp, clothes.category.slot);
    const picked = formFor(studio.settings[formKey(clothes.gender)], part).form;
    return picked ? formName(picked.id) : '';
  });

  function openLayer() {
    if (studio.kind !== 'clothing') clothes.show(clothes.rows[0]?.drawable || 0);
    studio.layer = 'car';
    go('studio');
  }

  function typeRange(side: 'from' | 'to', event: Event) {
    const input = event.currentTarget as HTMLInputElement;
    const value = Math.max(0, Math.min(Math.max(0, clothes.drawables - 1), Math.round(+input.value || 0)));

    clothes[side] = value;
    input.value = String(value);
  }
</script>

<div class="vbody">
  <aside>
    <div class="seg wide gender">
      {#each GENDERS as [gender, label] (gender)}
        <button type="button" class:on={clothes.gender === gender} onclick={() => clothes.pick(gender, clothes.category)}>{label}</button>
      {/each}
    </div>
    {#each CATEGORIES as category (`${category.isProp}:${category.slot}`)}
      <button type="button" class="filt" class:on={clothes.category === category} onclick={() => clothes.pick(clothes.gender, category)}>
        <span>{category.label}</span>
        <span class="c">{clothes.loading ? '' : photographed[`${category.isProp}:${category.slot}`] || 0}</span>
      </button>
    {/each}
  </aside>
  <div class="vcol">
    <div class="search">
      <Icon name="search" />
      <input type="text" inputmode="numeric" placeholder="Search a drawable number" bind:value={clothes.search} />
    </div>
    <div class="card addon range">
      <span>{clothes.counting ? 'Reading the pieces in game' : `${clothes.drawables} drawables and ${textureTotal} textures in game`}</span>
      <div class="line">
        <em>From</em>
        <input type="number" min="0" max={Math.max(0, clothes.drawables - 1)} aria-label="From" value={clothes.from} onchange={(e) => typeRange('from', e)} />
        <em>To</em>
        <input type="number" min="0" max={Math.max(0, clothes.drawables - 1)} aria-label="To" value={clothes.to} onchange={(e) => typeRange('to', e)} />
        <button type="button" class="second" disabled={!clothes.drawables} onclick={() => clothes.selectRange()}>Select range</button>
      </div>
      <div class="carrow every">
        <span>Every texture</span>
        <div class="seg">
          <button type="button" class:on={!clothes.every} onclick={() => (clothes.every = false)}>Off</button>
          <button type="button" class:on={clothes.every} onclick={() => (clothes.every = true)}>On</button>
        </div>
      </div>
      <div class="carrow every">
        <span>Worn by</span>
        <div class="readout">
          <span class="chip">{wornBy}</span>
          {#if form}<span class="chip">{form}</span>{/if}
          <button type="button" class="second" title="Opens the Clothes layer of the Studio" onclick={openLayer}>Change</button>
        </div>
      </div>
    </div>
    <div class="visible">
      <button type="button" onclick={() => clothes.selectVisible(!allChecked)}>
        <span class="box" class:on={allChecked}>{#if allChecked}<Icon name="check" />{/if}</span>
        <span>Select visible</span>
      </button>
    </div>
    <div class="list" bind:clientHeight={viewHeight} onscroll={(e) => (scrollTop = (e.currentTarget as HTMLElement).scrollTop)}>
      {#if clothes.counting}
        <div class="loadline"><span class="spin"></span><span>Reading the pieces in game</span></div>
        {#each SKELETON as w, i (i)}
          <div class="skel"><span class="b1"></span><span class="col"><span style="width:{w}%"></span><span></span></span><span class="b2"></span></div>
        {/each}
      {:else if clothes.countError}
        <div class="none">
          <b>The pieces could not be read</b>
          <p>{clothes.countError} Try again in a moment.</p>
          <button type="button" onclick={() => clothes.count()}>Try again</button>
        </div>
      {:else if noResults}
        <div class="none">
          <b>No drawable starts with "{clothes.search}"</b>
          <p>Drawables are numbered from 0 to {clothes.drawables - 1} in this category.</p>
          <button type="button" onclick={() => (clothes.search = '')}>Show all</button>
        </div>
      {:else if !clothes.rows.length}
        <div class="none">
          <b>Nothing in this category</b>
          <p>The game has no {clothes.category.label.toLowerCase()} for this gender.</p>
        </div>
      {:else}
        <div style="height:{first * PITCH}px"></div>
        {#each clothes.rows.slice(first, last) as piece (piece.drawable)}
          {@const status = clothes.statusOf(piece)}
          {@const on = !!clothes.sel[piece.drawable]}
          {@const error = status === 'failed' ? clothes.errorOf(piece) : ''}
          <button type="button" class="row" class:on onclick={() => clothes.toggle(piece.drawable)}>
            <span class="box" class:on>{#if on}<Icon name="check" />{/if}</span>
            <span class="mid">
              <b>{clothes.category.label} {piece.drawable}</b>
              <span class="under">
                {#if error}
                  <span class="sub red" title={error}>{error}</span>
                {:else}
                  <span class="code">{piece.name}</span>
                  <span class="sub">{textures(piece)}</span>
                {/if}
              </span>
            </span>
            <span class="tag {status}">{LABEL[status]}</span>
          </button>
        {/each}
        <div style="height:{(clothes.rows.length - last) * PITCH}px"></div>
      {/if}
    </div>
  </div>
</div>
<footer class="foot">
  {#if count > 0}
    <span class="selcount">{count} selected</span>
    <button type="button" class="clear" onclick={() => clothes.clearSel()}>Clear</button>
  {/if}
  <button type="button" class="cta accent" {disabled} onclick={() => clothes.start()}>
    <Icon name="camera" />
    <span>{cta}</span>
  </button>
</footer>
