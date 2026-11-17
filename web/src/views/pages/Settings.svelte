<script lang="ts">
  import '../../styles/gallery.css';
  import '../../styles/studio.css';
  import '../../styles/settings.css';
  import { uploads, SWATCHES } from '../../stores';
  import { toClipboard } from '../../lib/clipboard';
  import Icon from '../components/Icon.svelte';

  const config = $derived(uploads.config);
  const on = $derived(config.service !== 'off');
  const ready = $derived(on && config.hasToken);
  const photos = $derived(uploads.photos);
  const linked = $derived(photos.filter((photo) => photo.url).length);
  const PLACES: [typeof config.service, string][] = [
    ['off', 'Nowhere'],
    ['fivemanage', 'Fivemanage'],
    ['discord', 'Discord'],
    ['folder', 'Server folder'],
  ];
  const KEYS: Record<string, { label: string; line: string; help: string }> = {
    fivemanage: {
      label: 'API token',
      line: 'set evolent_studio:fivemanage "your-token"',
      help: 'On fivemanage.com open your dashboard and make a token for images.',
    },
    discord: {
      label: 'Webhook link',
      line: 'set evolent_studio:discord "https://discord.com/api/webhooks/..."',
      help: 'In Discord open the channel settings, Integrations, Webhooks, make one and copy its link.',
    },
  };
  const key = $derived(KEYS[config.service]);
  let copied = $state(false);
  let copiedLine = $state(false);

  function copyLine() {
    toClipboard(key.line);
    copiedLine = true;
    setTimeout(() => (copiedLine = false), 1500);
  }

  function copyAll() {
    const links: Record<string, string> = {};
    for (const photo of photos) if (photo.url) links[photo.key] = photo.url;

    toClipboard(JSON.stringify(links, null, 2));
    copied = true;
    setTimeout(() => (copied = false), 1500);
  }
</script>

<div class="scroll settings">
  <section class="setcard">
    <div class="sethead">
      <span class="lens"><Icon name="link" /></span>
      <div>
        <b>Save pictures</b>
        <p>Save each photo somewhere and get a link that other scripts, a website or Discord can show. The garage app does not need this, it paints the photos itself.</p>
      </div>
    </div>

    <span class="plab">Save to</span>
    <div class="opts two">
      {#each PLACES as [id, label] (id)}
        <button type="button" class="opt" class:on={config.service === id} onclick={() => uploads.set({ service: id })}>{label}</button>
      {/each}
    </div>

    {#if on}
      {#if config.service === 'discord'}
        <p class="quiet">Every photo is posted into the channel of the webhook. Discord's own links stop working outside Discord after about a day, so for a website pick another place.</p>
      {/if}
      {#if !key}
        <p class="quiet lead">Pictures go into the photos folder of this resource on the server, one file per model. No key is needed. Other pages can show a new file after the resource is restarted.</p>
      {:else}
      <span class="plab">{key.label}</span>
      {#if config.hasToken}
        <span class="chip ok keyset"><Icon name="check" />Set in server.cfg, ends in {config.tokenEnd}</span>
      {:else}
        <p class="quiet lead">{key.help} Add it to server.cfg, then restart this resource.</p>
        <div class="linkrow keyline">
          <input readonly value={key.line} aria-label="server.cfg line" />
          <button type="button" class="second" onclick={copyLine}>{copiedLine ? 'Copied' : 'Copy'}</button>
        </div>
      {/if}
      {/if}

      <div class="carrow setrow">
        <span>Save after every photo</span>
        <div class="seg">
          <button type="button" class:on={!config.auto} onclick={() => uploads.set({ auto: false })}>Off</button>
          <button type="button" class:on={config.auto} onclick={() => uploads.set({ auto: true })}>On</button>
        </div>
      </div>

      <div class="carrow">
        <span>File type</span>
        <div class="seg">
          <button type="button" class:on={config.format !== 'png'} onclick={() => uploads.set({ format: 'webp' })}>WebP</button>
          <button type="button" class:on={config.format === 'png'} onclick={() => uploads.set({ format: 'png' })}>PNG</button>
        </div>
      </div>
      <p class="quiet">WebP is several times smaller. Pick PNG when another script only reads .png files.</p>

      <span class="plab">Colours of the saved picture</span>
      <div class="colours setcolours">
        {#each [['primary', 'Primary'], ['secondary', 'Secondary']] as [which, label] (which)}
          <div class="grp">
            <span>{label}</span>
            <div class="sw">
              {#each SWATCHES as hex (hex)}
                <button type="button" aria-label={hex} class:on={config[which as 'primary' | 'secondary'] === hex} style:background={hex}
                  onclick={() => uploads.set({ [which]: hex })}></button>
              {/each}
            </div>
          </div>
        {/each}
      </div>
      <p class="quiet">A link shows one picture, so it has one paint. Pick the one your site or Discord should show.</p>

      <span class="plab">Photos</span>
      <div class="chips">
        <span class="chip num">{photos.length} {photos.length === 1 ? 'photo' : 'photos'}</span>
        <span class="chip num">{linked} with a link</span>
      </div>
      {#if uploads.progress}
        <div class="upbar"><i style="width:{(uploads.progress.done / Math.max(1, uploads.progress.total)) * 100}%"></i></div>
        <p class="quiet">Saving {uploads.progress.done} of {uploads.progress.total}. Keep the menu open.</p>
      {/if}
      {#if uploads.error}<p class="quiet red">{uploads.error}</p>{/if}
      <div class="acts small">
        <button type="button" class="act" disabled={!ready || !!uploads.progress || linked === photos.length} onclick={() => uploads.all(false)}>
          <Icon name="upload" /><span>Save the {photos.length - linked} without a link</span>
        </button>
        <button type="button" class="act" disabled={!ready || !!uploads.progress || !photos.length} onclick={() => uploads.all(true)}>
          <Icon name="retake" /><span>Save all again</span>
        </button>
      </div>
      <div class="acts small">
        <button type="button" class="act" disabled={!linked} onclick={copyAll}><Icon name="copy" /><span>{copied ? 'Copied' : 'Copy all links'}</span></button>
      </div>
      <p class="quiet">Vehicles, props and clothes are counted together. Other scripts get a link with exports.evolent_studio:GetUrl(model) on the server, or GetImageUrl(kind, name) for a prop or a piece of clothing.</p>
    {/if}
  </section>
</div>
