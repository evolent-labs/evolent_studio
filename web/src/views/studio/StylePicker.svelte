<script lang="ts">
  import '../../styles/studio.css';
  import { library } from '../../stores';
  import Icon from '../components/Icon.svelte';

  let open = $state(false);
  let styleName = $state('');
  let doomed = $state('');
  const current = $derived(library.styles.find((style) => style.id === library.style));
  const hint = $derived.by(() => {
    if (current) return 'Saved style';
    return library.styles.length ? `${library.styles.length} saved, pick one` : 'Keep this look under a name';
  });

  function deleteStyle(id: string) {
    if (doomed !== id) {
      doomed = id;
      return;
    }

    library.removeStyle(id);
    doomed = '';
  }

  function keepStyle() {
    library.saveNewStyle(styleName);
    styleName = '';
  }
</script>

<div class="stylebar" class:open>
  <button type="button" class="stylepick" aria-expanded={open} onclick={() => (open = !open)}>
    <span class="lic"><Icon name="layers" /></span>
    <span class="ltxt"><b>{current?.name || 'Styles'}</b><span>{hint}</span></span>
    <span class="chev"><Icon name="back" /></span>
  </button>
  {#if open}
    <div class="styles">
      {#each library.styles as style (style.id)}
        <div class="lrow" class:sel={library.style === style.id}>
          <button type="button" class="lpick" onclick={() => library.useStyle(style)}>
            <span class="ltxt"><b>{style.name}</b></span>
          </button>
          <button type="button" class="leye" class:sure={doomed === style.id} aria-label="Delete style"
            title={doomed === style.id ? 'Click again to delete' : 'Delete'} onclick={() => deleteStyle(style.id)}><Icon name="trash" /></button>
        </div>
      {/each}
      <div class="saveplace">
        <input type="text" maxlength="32" placeholder="Name, e.g. Dealership" bind:value={styleName} />
        <button type="button" class="second" disabled={!styleName.trim()} onclick={keepStyle}>Keep</button>
      </div>
      {#if current}
        <button type="button" class="ladd" onclick={() => library.saveStyle(current.name)}><Icon name="check" />Update {current.name}</button>
      {/if}
    </div>
  {/if}
</div>
