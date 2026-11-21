<script lang="ts">
  import { untrack } from 'svelte';
  import '../../styles/studio.css';
  import {
    fleet,
    props,
    clothes,
    session,
    studio,
    CATEGORIES,
    GENDERS,
    KIND_NAMES,
    MANNEQUIN_NOTES,
    WORN_BY_HINTS,
    categoryOf,
    clothingName,
    keyOf,
    parseClothing,
    type Category,
    type Gender,
    type SubjectKind,
  } from '../../stores';
  import { nui } from '../../lib/nui';
  import Icon from '../components/Icon.svelte';
  import Range from '../components/Range.svelte';
  import ColourPicker from '../components/ColourPicker.svelte';
  import Dropdown from '../components/Dropdown.svelte';
  import WornBy from '../components/WornBy.svelte';
  import Expressions from './Expressions.svelte';
  import MannequinForms from './MannequinForms.svelte';

  const KINDS: SubjectKind[] = ['vehicle', 'prop', 'clothing'];

  const settings = $derived(studio.settings);
  const real = $derived(settings.place !== 'green');
  const piece = $derived(studio.kind === 'clothing' ? parseClothing(studio.name) : null);
  const textures = $derived(piece ? clothes.textures[piece.drawable] || 1 : 1);
  const cameraKey = $derived(piece ? studio.cameraKey(piece.gender, piece.isProp, piece.slot) : '');
  const ownCamera = $derived(!!cameraKey && !!studio.cameras[cameraKey]);
  const borrowedCamera = $derived.by(() => {
    if (!piece || ownCamera) return false;

    const other = piece.gender === 'male' ? 'female' : 'male';
    return !!studio.cameras[studio.cameraKey(other, piece.isProp, piece.slot)];
  });
  const categoryName = $derived(piece ? (categoryOf(piece.isProp, piece.slot)?.label || 'Piece').toLowerCase() : '');
  const genderName = $derived(piece?.gender === 'female' ? 'female' : 'male');

  let face = $state(0);

  $effect(() => {
    face = studio.face;
  });

  $effect(() => {
    if (!piece) return;

    const { gender, isProp, slot } = piece;
    const category = categoryOf(isProp, slot);
    const isOther = gender !== clothes.gender || category !== clothes.category || !clothes.counted;

    if (category && isOther) untrack(() => clothes.pick(gender, category));
  });

  let propSearch = $state('');
  const propTerm = $derived(propSearch.trim().toLowerCase());
  const propHits = $derived(propTerm ? props.list.filter((prop) => prop.id.indexOf(propTerm) > -1).slice(0, 6) : []);
  const typedProp = $derived(/^[a-z0-9_-]+$/.test(propTerm) && !propHits.some((prop) => prop.id === propTerm) ? propTerm : '');

  function pickKind(kind: SubjectKind) {
    if (kind === studio.kind) return;

    if (kind === 'vehicle') {
      studio.showCar(studio.model || fleet.list[0]?.id || '');
    } else if (kind === 'prop') {
      const first = props.list[0]?.id;
      if (first) studio.show(keyOf('prop', first));
      else studio.carError = 'Add a prop on the Props page first.';
    } else {
      studio.show(keyOf('clothing', clothes.nameOf(0, 0)));
    }
  }

  function showProp(id: string) {
    propSearch = '';
    studio.show(keyOf('prop', id));
  }

  function stepProp(by: number) {
    const list = props.list;
    if (!list.length) return;

    const at = list.findIndex((prop) => prop.id === studio.name);
    showProp(list[(at + by + list.length) % list.length].id);
  }

  function pickTypedProp(event: KeyboardEvent) {
    if (event.key === 'Enter' && (propHits[0] || typedProp)) showProp(propHits[0]?.id || typedProp);
  }

  function showPiece(gender: Gender, category: Category, drawable: number, texture: number) {
    const name = clothingName({ gender, isProp: category.isProp, slot: category.slot, drawable, texture });
    studio.show(keyOf('clothing', name));
  }

  function pickGender(gender: Gender) {
    if (!piece || gender === piece.gender) return;

    clothes.pick(gender, clothes.category);
    showPiece(gender, clothes.category, 0, 0);
  }

  function pickCategory(category: Category) {
    if (!piece) return;

    clothes.pick(piece.gender, category);
    showPiece(piece.gender, category, 0, 0);
  }

  function stepDrawable(by: number) {
    if (!piece || !clothes.drawables) return;

    const drawable = (piece.drawable + by + clothes.drawables) % clothes.drawables;
    showPiece(piece.gender, clothes.category, drawable, 0);
  }

  function stepTexture(by: number) {
    if (!piece) return;

    showPiece(piece.gender, clothes.category, piece.drawable, (piece.texture + by + textures) % textures);
  }

  function typeDrawable(event: Event) {
    const input = event.currentTarget as HTMLInputElement;
    const most = Math.max(0, clothes.drawables - 1);
    const drawable = Math.max(0, Math.min(most, Math.round(+input.value || 0)));

    input.value = String(drawable);
    if (piece) showPiece(piece.gender, clothes.category, drawable, 0);
  }

  function turnTo(heading: number) {
    face = heading;
    nui('car:setHeading', { h: heading });
  }
</script>

<span class="plab lead">In the studio</span>
<div class="seg wide subjectkind">
  {#each KINDS as kind (kind)}
    <button type="button" class:on={studio.kind === kind} onclick={() => pickKind(kind)}>{KIND_NAMES[kind]}</button>
  {/each}
</div>
{#if studio.kind !== 'vehicle' && studio.carError}<p class="quiet red">{studio.carError}</p>{/if}
{#if studio.kind === 'prop'}
  <span class="plab">Prop in the studio</span>
  <div class="carpick">
    <button type="button" class="sq" aria-label="Prop before" title="The prop before this one" onclick={() => stepProp(-1)}><Icon name="back" /></button>
    <input type="text" maxlength="64" placeholder={studio.name || 'Search a prop'} bind:value={propSearch} onkeydown={pickTypedProp} />
    <button type="button" class="sq fwd" aria-label="Prop after" title="The prop after this one" onclick={() => stepProp(1)}><Icon name="back" /></button>
  </div>
  {#if propTerm}
    <div class="carhits">
      {#each propHits as prop (prop.id)}
        <button type="button" class="carhit" onclick={() => showProp(prop.id)}><b>{prop.id}</b><span>{prop.status === 'ready' ? 'Photographed' : 'No photo yet'}</span></button>
      {/each}
      {#if typedProp}
        <button type="button" class="carhit" onclick={() => showProp(typedProp)}><b>Try model name</b><span>{typedProp}</span></button>
      {/if}
      {#if !propHits.length && !typedProp}<p class="quiet">No prop with that name.</p>{/if}
    </div>
  {:else}
    <p class="quiet">Type a model name, or step through the prop list with the arrows.</p>
  {/if}
{:else if studio.kind === 'clothing' && piece}
  <span class="plab">Piece</span>
  <div class="seg wide">
      {#each GENDERS as [gender, label] (gender)}
        <button type="button" class:on={piece.gender === gender} onclick={() => pickGender(gender)}>{label}</button>
      {/each}
  </div>
  <Dropdown label="Category" value={clothes.category} options={CATEGORIES.map((category) => ({ value: category, label: category.label }))} onchange={pickCategory} />
  <div class="carpick">
    <button type="button" class="sq" aria-label="Drawable before" onclick={() => stepDrawable(-1)}><Icon name="back" /></button>
    <input type="number" min="0" max={Math.max(0, clothes.drawables - 1)} aria-label="Drawable" value={piece.drawable} onchange={typeDrawable} />
    <button type="button" class="sq fwd" aria-label="Drawable after" onclick={() => stepDrawable(1)}><Icon name="back" /></button>
  </div>
  <p class="quiet">{clothes.counting ? 'Reading the pieces in game' : `Pieces 0 to ${Math.max(0, clothes.drawables - 1)} in this category`}</p>
  <div class="carrow">
    <span>Texture {piece.texture + 1} of {textures}</span>
    <div class="seg">
      <button type="button" aria-label="Texture before" onclick={() => stepTexture(-1)}>Before</button>
      <button type="button" aria-label="Texture after" onclick={() => stepTexture(1)}>Next</button>
    </div>
  </div>
  <span class="plab">Worn by<em class="scope">All clothes photos</em></span>
  <WornBy />
  <p class="quiet">{MANNEQUIN_NOTES[session.mannequin.status] ? `${WORN_BY_HINTS[settings.wornBy]} Mannequin: ${MANNEQUIN_NOTES[session.mannequin.status].toLowerCase()}.` : WORN_BY_HINTS[settings.wornBy]}</p>
  {#if settings.wornBy === 'person' && session.expressions.length}
    <span class="plab">Expression<em class="scope">All clothes photos</em></span>
    <Expressions />
  {/if}
  {#if settings.wornBy === 'mannequin' && session.mannequin.status === 'ready'}
    <span class="plab">Mannequin form<em class="scope">{piece.gender === 'female' ? 'Female pieces' : 'Male pieces'}</em></span>
    <MannequinForms {piece} category={categoryName} />
    <ColourPicker label="Mannequin colour" value={settings.mannequinColour} onchange={(mannequinColour) => studio.change({ mannequinColour }, true)} />
  {/if}
  <span class="plab">Camera<em class="scope">{piece.gender === 'female' ? 'Female' : 'Male'} {categoryName}</em></span>
  <p class="quiet lead">
    {#if ownCamera}Kept for this category.
    {:else if borrowedCamera}Uses the camera kept for the other gender.
    {:else}Starts at the usual front view. Turn it, then keep it for this category.{/if}
  </p>
  <div class="acts small">
    <button type="button" class="act" onclick={() => studio.keepCamera(piece.gender, piece.isProp, piece.slot, true)}><Icon name="camera" /><span>Keep this camera</span></button>
    <button type="button" class="act" disabled={!ownCamera} onclick={() => studio.keepCamera(piece.gender, piece.isProp, piece.slot, false)}><Icon name="trash" /><span>Forget it</span></button>
  </div>
{/if}
{#if real && studio.kind !== 'vehicle'}
  <div class="facerow">
    <div class="sliders flush">
      <Range label="Facing" value={face} min={0} max={359} text="{face}°" onchange={turnTo} />
    </div>
    <button type="button" class="second" onclick={() => nui('car:resetPosition')}>Back to start</button>
  </div>
{/if}
