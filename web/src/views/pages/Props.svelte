<script lang="ts">
  import '../../styles/vehicles.css';
  import { session, queue, props, type PictureFilter, type Status } from '../../stores';
  import Icon from '../components/Icon.svelte';

  const FILTERS: [PictureFilter, string][] = [
    ['all', 'All'],
    ['missing', 'Missing'],
    ['ready', 'Ready'],
    ['failed', 'Failed'],
  ];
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
  const last = $derived(Math.min(props.rows.length, Math.ceil((scrollTop + viewHeight) / PITCH) + 4));

  const allChecked = $derived(props.rows.length > 0 && props.rows.every((row) => props.sel[row.id]));
  const count = $derived(props.selected.length);
  const disabled = $derived(count === 0 || !!session.block);
  const cta = $derived.by(() => {
    if (count === 0) return 'Select props to photograph';
    return queue.active ? `Add ${count} to queue` : `Photograph ${count} selected`;
  });
  const noResults = $derived(!props.loading && props.rows.length === 0 && !!props.search.trim());

  function origin(added?: boolean, sizeKb?: number) {
    if (sizeKb) return `${sizeKb} KB`;
    return added ? 'Added in the menu' : 'From config.lua';
  }

  function toggleAdd() {
    props.addOpen = !props.addOpen;
    props.addErr = '';
  }

  function addSearch() {
    props.addOpen = true;
    props.addCode = props.search.trim();
    props.addErr = '';
  }
</script>

<div class="vbody">
  <aside>
    {#each FILTERS as [key, label] (key)}
      <button type="button" class="filt" class:on={props.filter === key} onclick={() => (props.filter = key)}>
        <span>{label}</span>
        <span class="c" class:red={key === 'failed' && props.counts.failed > 0}>{props.loading ? '' : props.counts[key]}</span>
      </button>
    {/each}
    <button type="button" class="dashed" onclick={() => props.selectWhere((prop) => prop.status === 'missing')}>Select all missing</button>
    <button type="button" class="addbtn" class:on={props.addOpen} onclick={toggleAdd}>
      <Icon name="plus" /><span>Add prop</span>
    </button>
  </aside>
  <div class="vcol">
    <div class="search">
      <Icon name="search" />
      <input type="text" placeholder="Search model name" bind:value={props.search} />
    </div>
    {#if props.addOpen}
      <div class="card addon">
        <span>Add any object model, a game prop or one of your own</span>
        <div class="line">
          <input type="text" placeholder="Model name, e.g. prop_bench_01a" class:err={!!props.addErr} bind:value={props.addCode}
            oninput={() => (props.addErr = '')} onkeydown={(e) => e.key === 'Enter' && props.add()} />
          <button type="button" class="add accent" onclick={() => props.add()}>Add</button>
        </div>
        {#if props.addErr}<span class="msg">{props.addErr}</span>{/if}
      </div>
    {/if}
    <div class="visible">
      <button type="button" onclick={() => props.selectVisible(!allChecked)}>
        <span class="box" class:on={allChecked}>{#if allChecked}<Icon name="check" />{/if}</span>
        <span>Select visible</span>
      </button>
    </div>
    <div class="list" bind:clientHeight={viewHeight} onscroll={(e) => (scrollTop = (e.currentTarget as HTMLElement).scrollTop)}>
      {#if props.loading}
        <div class="loadline"><span class="spin"></span><span>Loading props from the server</span></div>
        {#each SKELETON as w, i (i)}
          <div class="skel"><span class="b1"></span><span class="col"><span style="width:{w}%"></span><span></span></span><span class="b2"></span></div>
        {/each}
      {:else if noResults}
        <div class="none">
          <b>No props match "{props.search}"</b>
          <p>Check the spelling, or add the prop with its model name.</p>
          <button type="button" onclick={addSearch}>Add {props.search}</button>
        </div>
      {:else if !props.list.length}
        <div class="none">
          <b>No props yet</b>
          <p>Add a prop with its model name, or list your props in config.lua under Props.</p>
          <button type="button" onclick={toggleAdd}>Add a prop</button>
        </div>
      {:else if !props.rows.length}
        <div class="none">
          <b>Nothing in this list</b>
          <p>No prop fits this filter right now. Pick All to see every prop.</p>
          <button type="button" onclick={() => (props.filter = 'all')}>Show all</button>
        </div>
      {:else}
        <div style="height:{first * PITCH}px"></div>
        {#each props.rows.slice(first, last) as prop (prop.id)}
          {@const status = props.statusOf(prop)}
          {@const on = !!props.sel[prop.id]}
          <button type="button" class="row" class:on onclick={() => props.toggle(prop.id)}>
            <span class="box" class:on>{#if on}<Icon name="check" />{/if}</span>
            <span class="mid">
              <b title={prop.id}>{prop.id}</b>
              <span class="under">
                <span class="sub" class:red={status === 'failed' && !!prop.error}>{status === 'failed' && prop.error ? prop.error : origin(prop.added, prop.sizeKb)}</span>
              </span>
            </span>
            <span class="tag {status}">{LABEL[status]}</span>
          </button>
        {/each}
        <div style="height:{(props.rows.length - last) * PITCH}px"></div>
      {/if}
    </div>
  </div>
</div>
<footer class="foot">
  {#if count > 0}
    <span class="selcount">{count} selected</span>
    <button type="button" class="clear" onclick={() => props.clearSel()}>Clear</button>
  {/if}
  <button type="button" class="cta accent" {disabled} onclick={() => props.start()}>
    <Icon name="camera" />
    <span>{cta}</span>
  </button>
</footer>
