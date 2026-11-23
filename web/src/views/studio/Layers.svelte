<script lang="ts">
  import '../../styles/studio.css';
  import { studio, library, nameOf, KIND_NAMES, type Layer } from '../../stores';
  import { PRESETS, shapeName, sizeText, type Look } from '../../lib/look';
  import Icon from '../components/Icon.svelte';

  const settings = $derived(studio.settings);
  const real = $derived(settings.place !== 'green');
  const presetOf = (look: Look) =>
    PRESETS.find(([, , preset]) => Object.entries(preset).every(([key, value]) => look[key as keyof Look] === value))?.[1];
  const KINDS = {
    none: 'See-through',
    solid: 'Colour',
    linear: 'Gradient',
    radial: 'Spotlight',
    studio: 'Studio',
    image: 'Picture',
  } as const;
  const SKIES = { sun: 'Sunny', soft: 'Soft', cloudy: 'Cloudy' } as const;
  const angleLabel = (angle: string) =>
    angle.replace('front34', 'Front corner').replace('rear34', 'Rear corner').replace(/^./, (first) => first.toUpperCase());
  const bgName = $derived(settings.place === 'set' ? 'Studio set' : real ? 'Real place' : presetOf(settings) || KINDS[settings.bg]);
  const angleName = $derived(studio.angle ? angleLabel(studio.angle) : `${Math.round(settings.rot)}° around`);
  const frameName = $derived(shapeName(settings.frame, studio.word));
  const fileName = (src: string) =>
    src
      .replace(/^https?:\/\/[^/]+\//i, '')
      .split(/[/?#]/)
      .filter(Boolean)
      .pop() || 'Picture';

  type Row = { id: Layer; icon: string; name: string; sub: string; eye?: boolean };

  const items = (back: boolean) => {
    const list: Row[] = [];

    settings.texts.forEach((text, i) => {
      if (text.back !== back) return;
      list.push({ id: `text${i}`, icon: 'text', name: text.t.trim() || 'Empty text', sub: 'Text', eye: true });
    });

    settings.images.forEach((image, i) => {
      if (image.back !== back) return;
      list.push({ id: `img${i}`, icon: 'picture', name: fileName(image.src), sub: 'Picture', eye: true });
    });

    return list;
  };

  const rows = $derived.by(() => {
    const photoSub = real ? `${settings.width} px` : `${frameName}, ${sizeText(settings, settings.width)}`;
    const rig = studio.kind === 'vehicle' ? settings.rig : settings.itemRig;
    const lightParts = [real ? '' : SKIES[settings.sky], rig ? 'studio lights' : '', settings.glow ? 'colour light' : ''];
    const list: Row[] = [
      { id: 'photo', icon: 'frame', name: 'Photo', sub: photoSub },
      { id: 'camera', icon: 'camera', name: 'Camera', sub: angleName },
      { id: 'light', icon: 'bulb', name: 'Light', sub: lightParts.filter(Boolean).join(', ').replace(/^./, (first) => first.toUpperCase()) || 'Colour light off' },
    ];

    if (!real) list.push(...items(false));
    list.push({ id: 'car', icon: studio.icon, name: KIND_NAMES[studio.kind], sub: nameOf(studio.key) || 'Vehicle' });

    if (!real) {
      const floorParts = [settings.shadow && 'Shadow', settings.reflect && 'Mirror'].filter(Boolean);
      const floorSub = floorParts.length ? floorParts.join(' and ') : 'Off';
      list.push(...items(true));
      list.push({ id: 'floor', icon: 'floor', name: 'Floor', sub: floorSub, eye: true });
    }

    list.push({ id: 'bg', icon: 'image', name: 'Background', sub: bgName });

    return list;
  });
</script>

<div class="layers" class:locked={studio.locked}>
  {#each rows as row (row.id)}
    {@const on = studio.showing(row.id)}
    <div class="lrow" class:sel={studio.layer === row.id} class:off={row.eye && !on} class:car={row.id === 'car'}>
      <button type="button" class="lpick" onclick={() => (studio.layer = row.id)}>
        <span class="lic"><Icon name={row.icon} /></span>
        <span class="ltxt"><b>{row.name}</b><span>{row.sub}</span></span>
      </button>
      {#if row.eye}
        <button type="button" class="leye" aria-label={on ? 'Hide' : 'Show'} onclick={() => studio.toggleLayer(row.id)}><Icon name={on ? 'eye' : 'eyeoff'} /></button>
      {/if}
    </div>
  {/each}
</div>
{#if real}
  <p class="quiet realnote">Texts, pictures and the floor are for photos on a backdrop.</p>
{:else}
  <div class="addrow addbar">
    <button type="button" class="ladd" disabled={settings.texts.length >= 3} onclick={() => studio.addText()}><Icon name="plus" />Text</button>
    <button type="button" class="ladd" disabled={settings.images.length >= 3} onclick={() => studio.addImage(library.pictures[0] || '')}><Icon name="plus" />Picture</button>
  </div>
{/if}
