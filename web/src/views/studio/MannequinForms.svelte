<script lang="ts">
  import { session, studio, bodyPartOf, formFor, formKey, formName, type Piece } from '../../stores';
  import FormPicture from '../components/FormPicture.svelte';

  let { piece, category }: { piece: Piece; category: string } = $props();

  const settings = $derived(studio.settings);
  const key = $derived(formKey(piece.gender));
  const picked = $derived(settings[key]);
  const part = $derived(bodyPartOf(piece.isProp, piece.slot));
  const used = $derived(formFor(picked, part));
  const usual = $derived(formFor('auto', part).form);
  const stays = $derived(picked !== 'auto' && used.isUsual);
</script>

<div class="tiles forms">
  <button type="button" class="tile" class:on={picked === 'auto'} disabled={studio.locked} onclick={() => studio.change({ [key]: 'auto' }, true)}>
    <span class="thumb"><FormPicture form={usual?.id || 'full'} gender={piece.gender} colour={settings.mannequinColour} /></span>
    <span class="tname">Auto</span>
  </button>
  {#each session.mannequin.forms as form (form.id)}
    {@const fits = !!part && form.carries.includes(part)}
    <button type="button" class="tile" class:on={picked === form.id} class:idle={!fits} disabled={studio.locked}
      title={fits ? undefined : `Not used for ${category}`} onclick={() => studio.change({ [key]: form.id }, true)}>
      <span class="thumb"><FormPicture form={form.id} gender={piece.gender} colour={settings.mannequinColour} /></span>
      <span class="tname">{formName(form.id)}</span>
    </button>
  {/each}
</div>
<p class="quiet">
  {#if stays}{formName(picked)} carries no {category}, so they go on {formName(used.form?.id || 'full').toLowerCase()}.
  {:else if picked === 'auto'}Auto picks {formName(usual?.id || 'full').toLowerCase()} for {category}.
  {:else}Other pieces stay on their usual form.{/if}
</p>
