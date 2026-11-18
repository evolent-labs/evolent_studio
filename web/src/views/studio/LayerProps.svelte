<script lang="ts">
  import '../../styles/studio.css';
  import { studio } from '../../stores';
  import PhotoProps from './PhotoProps.svelte';
  import CameraProps from './CameraProps.svelte';
  import LightProps from './LightProps.svelte';
  import CarProps from './CarProps.svelte';
  import SubjectProps from './SubjectProps.svelte';
  import FloorProps from './FloorProps.svelte';
  import BackgroundProps from './BackgroundProps.svelte';
  import TextProps from './TextProps.svelte';
  import ImageProps from './ImageProps.svelte';

  const settings = $derived(studio.settings);
  const real = $derived(settings.place !== 'green');
  const layer = $derived(
    (real && (studio.layer === 'floor' || studio.layer.startsWith('text') || studio.layer.startsWith('img'))) || !studio.exists(studio.layer)
      ? 'bg' : studio.layer,
  );
  const textIndex = $derived(layer.startsWith('text') ? +layer.slice(4) : -1);
  const imageIndex = $derived(layer.startsWith('img') ? +layer.slice(3) : -1);
  const ABOUT = {
    photo: ['Photo', 'Shape, size and quality of the picture'],
    camera: ['Camera', 'Where the picture is taken from'],
    light: ['Light', 'Daylight, studio lights and colour light'],
    floor: ['Floor', 'Shadow and mirror under the subject'],
    bg: ['Background', 'What stands behind the subject'],
    text: ['Text', 'A line of text in the picture'],
    img: ['Picture', 'A logo or a picture in the photo'],
  };
  const SUBJECTS = {
    vehicle: ['Car', 'The vehicle in the studio and how it stands'],
    prop: ['Prop', 'The object in the studio'],
    clothing: ['Clothes', 'The piece and what wears it'],
  };
  const about = $derived(
    layer === 'car' ? SUBJECTS[studio.kind] : ABOUT[layer.startsWith('text') ? 'text' : layer.startsWith('img') ? 'img' : (layer as 'photo')],
  );
</script>

<header class="layerhead"><b>{about[0]}</b><span>{about[1]}</span></header>
{#if layer === 'photo'}
  <PhotoProps />
{:else if settings.images[imageIndex]}
  <ImageProps index={imageIndex} />
{:else if layer === 'bg'}
  <BackgroundProps />
{:else if layer === 'floor'}
  <FloorProps />
{:else if layer === 'light'}
  <LightProps />
{:else if layer === 'camera'}
  <CameraProps />
{:else if layer === 'car'}
  <SubjectProps />
  {#if studio.kind === 'vehicle'}<CarProps />{/if}
{:else if settings.texts[textIndex]}
  <TextProps index={textIndex} />
{/if}
