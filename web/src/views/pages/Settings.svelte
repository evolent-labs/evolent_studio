<script lang="ts">
  import { uploads } from '../../stores';
  import { NOTES, PLACES, settingsView } from './saving.svelte';
  import Icon from '../components/Icon.svelte';
  import Swatches from './Swatches.svelte';

  const config = $derived(settingsView.config);
  const key = $derived(settingsView.key);
  const photos = $derived(settingsView.photos.length);
</script>

<div class="pg-body pg-scroll pg-settings">
  <div class="pg-intro">
    <span class="pg-lens"><Icon name="link" /></span>
    <div class="pg-titles">
      <b>Save pictures</b>
      <span>{NOTES.intro}</span>
    </div>
  </div>

  <section class="pg-card pg-set wide">
    <b class="pg-settitle">Save to</b>
    <div class="pg-places">
      {#each PLACES as place (place.id)}
        <button type="button" class="pg-place" class:on={config.service === place.id} onclick={() => uploads.set({ service: place.id })}>
          <Icon name={place.icon} />
          <b>{place.label}</b>
          <span>{place.note}</span>
        </button>
      {/each}
    </div>
    {#if config.service === 'discord'}<p class="quiet">{NOTES.discord}</p>{/if}
  </section>

  {#if settingsView.on}
    {#if !key}
      <section class="pg-card pg-set pg-keycard">
        <b class="pg-settitle">Server folder</b>
        <p class="quiet lead">{NOTES.folder}</p>
      </section>
    {:else if config.hasToken}
      <section class="pg-card pg-set pg-keycard pg-keyrow">
        <b class="pg-settitle">{key.label}</b>
        <span class="chip ok pg-keyset"><Icon name="check" />Set in server.cfg, ends in {config.tokenEnd}</span>
      </section>
    {:else}
      <section class="pg-card pg-set pg-keycard">
        <b class="pg-settitle">{key.label}</b>
        <p class="quiet lead">{key.help} {NOTES.keyEnd}</p>
        <div class="pg-linkrow">
          <input class="pg-input mono" readonly value={key.line} aria-label="server.cfg line" onfocus={(e) => (e.currentTarget as HTMLInputElement).select()} />
          <button type="button" class="second" onclick={() => settingsView.copyLine()}><Icon name="copy" /><span>{settingsView.copiedLine ? 'Copied' : 'Copy'}</span></button>
        </div>
      </section>
    {/if}
    <div class="pg-setgrid">
      <section class="pg-card pg-set">
        <b class="pg-settitle">Photos</b>
        <div class="pg-stats small">
          <div><span>Photographed</span><b>{photos}</b></div>
          <div><span>With a link</span><b class="ok">{settingsView.linked}</b></div>
        </div>
        {#if uploads.progress}
          <div class="upbar pg-upbar"><i style="width:{settingsView.share}%"></i></div>
          <p class="quiet">Saving {uploads.progress.done} of {uploads.progress.total}. Keep the menu open.</p>
        {/if}
        {#if uploads.error}<p class="quiet red">{uploads.error}</p>{/if}
        <div class="pg-setacts">
          <button type="button" class="second" disabled={!settingsView.canSaveMissing} onclick={() => uploads.all(false)}>
            <Icon name="upload" /><span>Save the {settingsView.unlinked} without a link</span>
          </button>
          <button type="button" class="second" disabled={!settingsView.canSaveAll} onclick={() => uploads.all(true)}>
            <Icon name="retake" /><span>Save all again</span>
          </button>
          <button type="button" class="second" disabled={!settingsView.linked} onclick={() => settingsView.copyAll()}>
            <Icon name="copy" /><span>{settingsView.copied ? 'Copied' : 'Copy all links'}</span>
          </button>
        </div>
        <p class="quiet pg-endnote">{NOTES.exports}</p>
      </section>

      <section class="pg-card pg-set">
        <b class="pg-settitle">Saved picture</b>
        <div class="pg-setrow">
          <span>Save after every photo</span>
          <div class="seg">
            <button type="button" class:on={!config.auto} onclick={() => uploads.set({ auto: false })}>Off</button>
            <button type="button" class:on={config.auto} onclick={() => uploads.set({ auto: true })}>On</button>
          </div>
        </div>
        <div class="pg-setrow">
          <span>File type</span>
          <div class="seg">
            <button type="button" class:on={config.format !== 'png'} onclick={() => uploads.set({ format: 'webp' })}>WebP</button>
            <button type="button" class:on={config.format === 'png'} onclick={() => uploads.set({ format: 'png' })}>PNG</button>
          </div>
        </div>
        <p class="quiet">{NOTES.format}</p>
        <b class="pg-settitle sub">Colours of the saved picture</b>
        <div class="pg-paint stack">
          <Swatches label="Primary" value={config.primary} onpick={(hex) => uploads.set({ primary: hex })} />
          <Swatches label="Secondary" value={config.secondary} onpick={(hex) => uploads.set({ secondary: hex })} />
        </div>
        <p class="quiet">{NOTES.colours}</p>
      </section>
    </div>
  {/if}
</div>
