<script lang="ts">
  import '../../styles/gallery.css';
  import '../../styles/studio.css';
  import {
    session,
    fleet,
    props,
    clothes,
    gallery,
    uploads,
    clothingLabel,
    keyOf,
    parseKey,
    SWATCHES,
    type ImageKind,
    type SubjectKind,
  } from '../../stores';
  import { toClipboard } from '../../lib/clipboard';
  import Icon from '../components/Icon.svelte';
  import Painted from '../components/Painted.svelte';
  import Picture from '../components/Picture.svelte';

  const KINDS: [SubjectKind, string][] = [
    ['vehicle', 'Vehicles'],
    ['prop', 'Props'],
    ['clothing', 'Clothes'],
  ];

  const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  function ago(at?: number) {
    if (!at) return '';

    const days = Math.floor((Date.now() / 1000 - at) / 86400);
    if (days < 1) return 'Today';
    if (days === 1) return 'Yesterday';
    if (days < 7) return `${days} days ago`;
    if (days < 14) return '1 week ago';
    if (days < 31) return `${Math.floor(days / 7)} weeks ago`;
    if (days < 62) return '1 month ago';
    return `${Math.floor(days / 30)} months ago`;
  }

  function date(at?: number) {
    if (!at) return '';

    const taken = new Date(at * 1000);
    return `${taken.getDate()} ${MONTHS[taken.getMonth()]} ${taken.getFullYear()}`;
  }

  const term = $derived(gallery.search.trim().toLowerCase());
  const photos = $derived(
    fleet.photos.filter((vehicle) => !term || vehicle.name.toLowerCase().indexOf(term) > -1 || vehicle.id.indexOf(term) > -1),
  );
  const photo = $derived(gallery.detail && parseKey(gallery.detail).kind === 'vehicle' ? fleet.byId.get(gallery.detail) : undefined);
  const pictureName = (kind: ImageKind, id: string) => (kind === 'clothing' ? clothingLabel(id) : id);
  const storeOf = (kind: ImageKind) => (kind === 'prop' ? props : clothes);
  const imageKind = $derived<ImageKind>(gallery.kind === 'prop' ? 'prop' : 'clothing');
  const pictures = $derived(
    storeOf(imageKind).photos.filter(
      (row) => !term || pictureName(imageKind, row.id).toLowerCase().indexOf(term) > -1 || row.id.indexOf(term) > -1,
    ),
  );
  const total = $derived(gallery.kind === 'vehicle' ? fleet.photos.length : storeOf(imageKind).photos.length);
  const picture = $derived.by(() => {
    if (!gallery.detail) return undefined;

    const { kind, name } = parseKey(gallery.detail);
    if (kind === 'vehicle') return undefined;

    const row = storeOf(kind).byId.get(name);
    return row?.status === 'ready' ? { kind, row } : undefined;
  });
  let size = $state('');
  let copied = $state(false);
  let busy = $state(false);

  function openPhoto(id: string) {
    gallery.detail = id;
    gallery.confirm = false;
    size = '';
  }

  function closePhoto() {
    gallery.detail = null;
    gallery.confirm = false;
  }

  function copyLink(url: string) {
    toClipboard(url);
    copied = true;
    setTimeout(() => (copied = false), 1500);
  }

  async function saveLink(id: string) {
    busy = true;
    await uploads.one(id);
    busy = false;
  }

  async function saveImageLink(kind: ImageKind, id: string) {
    busy = true;
    await uploads.image(kind, id);
    busy = false;
  }

  function pickKind(kind: SubjectKind) {
    gallery.kind = kind;
    gallery.search = '';
  }
</script>

{#if !photo && !picture}
  <div class="gtop">
    <div class="opts three kinds">
      {#each KINDS as [kind, label] (kind)}
        <button type="button" class="opt" class:on={gallery.kind === kind} onclick={() => pickKind(kind)}>{label}</button>
      {/each}
    </div>
    <div class="search">
      <Icon name="search" />
      <input type="text" placeholder="Search photos" bind:value={gallery.search} />
    </div>
    {#if gallery.kind === 'vehicle'}
      <div class="colours">
        {#each [['primary', 'Primary'], ['secondary', 'Secondary']] as [which, label] (which)}
          <div class="grp">
            <span>{label}</span>
            <div class="sw">
              {#each SWATCHES as hex (hex)}
                <button type="button" aria-label={hex} class:on={gallery[which as 'primary' | 'secondary'] === hex} style:background={hex}
                  onclick={() => gallery.setColour(which as 'primary' | 'secondary', hex)}></button>
              {/each}
            </div>
          </div>
        {/each}
      </div>
    {/if}
    <div class="meta"><span>{total} {total === 1 ? 'photo' : 'photos'}</span><span>Newest first</span></div>
  </div>
  <div class="gscroll">
    {#if gallery.kind !== 'vehicle'}
      {#if !total}
        <div class="empty">
          <span class="icon"><Icon name={imageKind === 'prop' ? 'box' : 'shirt'} /></span>
          <b>No {imageKind === 'prop' ? 'props' : 'clothes'} photographed yet</b>
          <p>Pick them in the {imageKind === 'prop' ? 'Props' : 'Clothes'} list and press Photograph. Each one shows up here as one cut out picture.</p>
          <button type="button" onclick={() => (session.tab = imageKind === 'prop' ? 'props' : 'clothes')}>Open the {imageKind === 'prop' ? 'prop' : 'clothes'} list</button>
        </div>
      {:else if !pictures.length}
        <div class="empty">
          <b>No photo matches "{gallery.search}"</b>
          <p>Check the spelling, or search by model or clothing name.</p>
        </div>
      {/if}
      <div class="grid">
        {#each pictures as row (row.id)}
          <button type="button" class="photo" onclick={() => openPhoto(keyOf(imageKind, row.id))}>
            <span class="well"><Picture kind={imageKind} name={row.id} version={row.updatedAt} /></span>
            <span class="txt">
              <b>{pictureName(imageKind, row.id)}</b>
              <span class="mini"><span>{row.id}</span><span>{ago(row.updatedAt)}</span><span>{row.sizeKb} KB</span></span>
            </span>
          </button>
        {/each}
      </div>
    {:else}
      {#if !fleet.photos.length}
        <div class="empty">
          <span class="icon"><Icon name="grid" /></span>
          <b>No photos yet</b>
          <p>Pick vehicles in the list and press Photograph. Each car shows up here in any colour you pick above.</p>
          <button type="button" onclick={() => (session.tab = 'vehicles')}>Open vehicle list</button>
        </div>
      {:else if !photos.length}
        <div class="empty">
          <b>No photo matches "{gallery.search}"</b>
          <p>Check the spelling, or search by spawn code.</p>
        </div>
      {/if}
      <div class="grid">
        {#each photos as vehicle (vehicle.id)}
          <button type="button" class="photo" onclick={() => openPhoto(vehicle.id)}>
            <span class="well"><Painted model={vehicle.id} version={vehicle.updatedAt} /></span>
            <span class="txt">
              <b>{vehicle.name}</b>
              <span class="mini"><span>{vehicle.id}</span><span>{ago(vehicle.updatedAt)}</span><span>{vehicle.sizeKb} KB</span></span>
            </span>
          </button>
        {/each}
      </div>
    {/if}
  </div>
{:else if photo}
  <div class="scroll">
    <button type="button" class="back" onclick={closePhoto}><Icon name="back" /><span>Gallery</span></button>
    <div class="dgrid">
      <div class="bigimg"><Painted model={photo.id} version={photo.updatedAt} onsize={(w, h) => (size = `${w} × ${h}`)} /></div>
      <div class="dinfo">
        <h2>{photo.name}</h2>
        <div class="chips">
          <span class="chip">{photo.id}</span>
          <span class="chip dim2">Taken {date(photo.updatedAt)}</span>
          <span class="chip dim2">{photo.sizeKb} KB</span>
          {#if size}<span class="chip dim2">{size}</span>{/if}
        </div>
        {#if uploads.config.service !== 'off'}
          <div class="linkrow">
            {#if photo.url}
              <input type="text" readonly value={photo.url} onfocus={(e) => (e.currentTarget as HTMLInputElement).select()} />
              <button type="button" class="second" onclick={() => copyLink(photo.url || '')}>{copied ? 'Copied' : 'Copy link'}</button>
            {:else}
              <span class="quiet">No link yet.</span>
            {/if}
            <button type="button" class="second" disabled={busy || !uploads.config.hasToken} title={uploads.config.hasToken ? '' : 'Set the key in server.cfg'}
              onclick={() => saveLink(photo.id)}>{busy ? 'Saving' : photo.url ? 'Save again' : 'Save a link'}</button>
          </div>
          {#if uploads.error}<p class="quiet red">{uploads.error}</p>{/if}
        {/if}
        {#if !gallery.confirm}
          <div class="acts">
            <button type="button" class="act" disabled={!!session.block} onclick={() => gallery.retake(photo.id)}><Icon name="retake" /><span>Retake</span></button>
            <button type="button" class="act del" onclick={() => (gallery.confirm = true)}><Icon name="trash" /><span>Delete</span></button>
          </div>
        {:else}
          <div class="sure">
            <b>Delete this photo?</b>
            <p>Owners see the default image until you photograph this model again.</p>
            <div class="acts">
              <button type="button" class="cancel" onclick={() => (gallery.confirm = false)}>Cancel</button>
              <button type="button" class="kill" onclick={() => gallery.remove(photo.id)}><Icon name="trash" /><span>Delete photo</span></button>
            </div>
          </div>
        {/if}
      </div>
    </div>
  </div>
{:else if picture}
  {@const { kind, row } = picture}
  <div class="scroll">
    <button type="button" class="back" onclick={closePhoto}><Icon name="back" /><span>Gallery</span></button>
    <div class="dgrid">
      <div class="bigimg"><Picture {kind} name={row.id} version={row.updatedAt} onsize={(w, h) => (size = `${w} × ${h}`)} /></div>
      <div class="dinfo">
        <h2>{pictureName(kind, row.id)}</h2>
        <div class="chips">
          <span class="chip">{row.id}</span>
          <span class="chip dim2">Taken {date(row.updatedAt)}</span>
          <span class="chip dim2">{row.sizeKb} KB</span>
          {#if size}<span class="chip dim2">{size}</span>{/if}
        </div>
        {#if uploads.config.service !== 'off'}
          <div class="linkrow">
            {#if row.url}
              <input type="text" readonly value={row.url} onfocus={(e) => (e.currentTarget as HTMLInputElement).select()} />
              <button type="button" class="second" onclick={() => copyLink(row.url || '')}>{copied ? 'Copied' : 'Copy link'}</button>
            {:else}
              <span class="quiet">No link yet.</span>
            {/if}
            <button type="button" class="second" disabled={busy || !uploads.config.hasToken} title={uploads.config.hasToken ? '' : 'Set the key in server.cfg'}
              onclick={() => saveImageLink(kind, row.id)}>{busy ? 'Saving' : row.url ? 'Save again' : 'Save a link'}</button>
          </div>
          {#if uploads.error}<p class="quiet red">{uploads.error}</p>{/if}
        {/if}
        {#if !gallery.confirm}
          <div class="acts">
            <button type="button" class="act" disabled={!!session.block} onclick={() => gallery.retake(keyOf(kind, row.id))}><Icon name="retake" /><span>Retake</span></button>
            <button type="button" class="act del" onclick={() => (gallery.confirm = true)}><Icon name="trash" /><span>Delete</span></button>
          </div>
        {:else}
          <div class="sure">
            <b>Delete this photo?</b>
            <p>Other scripts get no picture of it until you photograph it again.</p>
            <div class="acts">
              <button type="button" class="cancel" onclick={() => (gallery.confirm = false)}>Cancel</button>
              <button type="button" class="kill" onclick={() => gallery.remove(keyOf(kind, row.id))}><Icon name="trash" /><span>Delete photo</span></button>
            </div>
          </div>
        {/if}
      </div>
    </div>
  </div>
{/if}
