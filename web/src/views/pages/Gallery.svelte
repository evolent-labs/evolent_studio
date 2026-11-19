<script lang="ts">
  import { session, gallery, uploads } from '../../stores';
  import { ago, count, date } from './format';
  import { galleryView, KINDS } from './album.svelte';
  import Icon from '../components/Icon.svelte';
  import Thumb from './Thumb.svelte';
  import Empty from './Empty.svelte';
  import Swatches from './Swatches.svelte';
  import Tabs from './Tabs.svelte';

  const tabs = $derived(KINDS.map(([id, label]) => ({ id: id as string, label, count: galleryView.totals[id] })));
  const item = $derived(galleryView.item);
  const empty = $derived(galleryView.empty);
</script>

{#if !item}
  <div class="pg-body">
    <div class="pg-toolbar">
      <div class="search">
        <Icon name="search" />
        <input type="text" placeholder="Search photos" bind:value={gallery.search} />
      </div>
    </div>
    {#if gallery.kind === 'vehicle'}
      <div class="pg-paint">
        <Swatches label="Primary" value={gallery.primary} onpick={(hex) => gallery.setColour('primary', hex)} />
        <Swatches label="Secondary" value={gallery.secondary} onpick={(hex) => gallery.setColour('secondary', hex)} />
      </div>
    {/if}
    <div class="pg-filters">
      <Tabs options={tabs} value={gallery.kind} onpick={(id) => galleryView.pickKind(id as typeof gallery.kind)} />
      <span class="pg-meta">{count(galleryView.total, 'photo')}, newest first</span>
    </div>
    <div class="pg-scroll">
      {#if empty}
        <Empty icon={empty.icon} title={empty.title} text={empty.text} action={empty.action} run={empty.run} />
      {:else}
        <div class="pg-grid">
          {#each galleryView.items as photo (photo.key)}
            <button type="button" class="pg-tile pg-photo" class:pg-two={photo.kind === 'clothing'} onclick={() => galleryView.open(photo.key)}>
              <span class="pg-well"><Thumb kind={photo.kind} name={photo.id} version={photo.updatedAt} ready /><span class="pg-kb">{photo.sizeKb} KB</span></span>
              <span class="pg-thead"><span class="pg-tname" title={photo.name}>{photo.name}</span></span>
              <span class="pg-tsub">
                {#if photo.kind !== 'prop'}<span class="code" title={photo.id}>{photo.id}</span>{/if}
                <span class="pg-tnote" class:right={photo.kind !== 'prop'}>{ago(photo.updatedAt)}</span>
              </span>
            </button>
          {/each}
        </div>
      {/if}
    </div>
  </div>
{:else}
  <div class="pg-body pg-scroll pg-detail">
    <div class="pg-lead">
      <button type="button" class="second pg-back" onclick={() => galleryView.close()}><Icon name="back" /><span>Gallery</span></button>
    </div>
    <div class="pg-big">
      <Thumb kind={item.kind} name={item.id} version={item.updatedAt} ready onsize={galleryView.measured} />
    </div>
    <div class="pg-dhead">
      <div class="pg-dname">
        <h2>{item.name}</h2>
        <div class="chips">
          <span class="chip code">{item.id}</span>
          <span class="chip">Taken {date(item.updatedAt)}</span>
          <span class="chip">{item.sizeKb} KB</span>
          {#if galleryView.size}<span class="chip">{galleryView.size}</span>{/if}
        </div>
      </div>
      {#if !gallery.confirm}
        <div class="pg-acts">
          <button type="button" class="second" disabled={!!session.block} onclick={() => galleryView.retake(item)}><Icon name="retake" /><span>Retake</span></button>
          <button type="button" class="second pg-danger" onclick={() => (gallery.confirm = true)}><Icon name="trash" /><span>Delete</span></button>
        </div>
      {/if}
    </div>
    {#if gallery.confirm}
      <div class="pg-sure">
        <div>
          <b>Delete this photo?</b>
          <p>{galleryView.removeNote}</p>
        </div>
        <div class="pg-acts">
          <button type="button" class="second" onclick={() => (gallery.confirm = false)}>Cancel</button>
          <button type="button" class="second pg-danger" onclick={() => galleryView.remove(item)}><Icon name="trash" /><span>Delete photo</span></button>
        </div>
      </div>
    {/if}
    {#if galleryView.linking}
      <div class="pg-linkblock" class:pg-bare={!item.url}>
        <div class="pg-titles">
          <b>Link</b>
          {#if !item.url}<span class="pg-nolink">No link yet.</span>{/if}
        </div>
        <div class="pg-linkrow">
          {#if item.url}
            <input type="text" class="pg-input mono" readonly value={item.url} onfocus={(e) => (e.currentTarget as HTMLInputElement).select()} />
            <button type="button" class="second" onclick={() => galleryView.copyLink(item.url || '')}>{galleryView.copied ? 'Copied' : 'Copy link'}</button>
          {/if}
          <button type="button" class="second" disabled={galleryView.busy || !galleryView.canSave} title={galleryView.canSave ? '' : 'Set the key in server.cfg'}
            onclick={() => galleryView.saveLink(item)}>{galleryView.saveLabel(item)}</button>
        </div>
        {#if uploads.error}<p class="quiet red">{uploads.error}</p>{/if}
      </div>
    {/if}
  </div>
{/if}
