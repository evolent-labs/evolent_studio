<script lang="ts" module>
  import { nui } from '../../lib/nui';
  import type { Gender } from '../../stores';

  const hairCounts = $state<Record<Gender, number>>({ male: 0, female: 0 });
  const asked: Record<Gender, boolean> = { male: false, female: false };

  async function countHair(gender: Gender) {
    if (asked[gender]) return;
    asked[gender] = true;

    const reply = await nui<{ ok: boolean; drawables?: number }>('clothes:count', { gender, slot: 2, isProp: false }, 30000);

    if (reply?.ok && reply.drawables) hairCounts[gender] = reply.drawables;
    else asked[gender] = false;
  }
</script>

<script lang="ts">
  import { session, studio, type Settings } from '../../stores';

  let { gender }: { gender: Gender } = $props();

  const suffix = $derived(gender === 'female' ? 'Female' : 'Male');
  const keys = $derived({
    skin: `personSkin${suffix}`,
    face: `personFace${suffix}`,
    hair: `personHair${suffix}`,
    hairColour: `personHairColour${suffix}`,
  } as const);
  const skin = $derived(studio.settings[keys.skin]);
  const face = $derived(studio.settings[keys.face]);
  const hair = $derived(studio.settings[keys.hair]);
  const hairColour = $derived(studio.settings[keys.hairColour]);
  const faces = $derived(session.person.faces[gender] || 0);
  const hairs = $derived(hairCounts[gender]);
  const skinName = $derived(session.person.skins.find((tone) => tone.id === skin)?.name || '');
  const scope = $derived(gender === 'female' ? 'Female clothes photos' : 'Male clothes photos');

  $effect(() => {
    countHair(gender);
  });

  function set(patch: Partial<Settings>) {
    studio.change(patch, true);
  }

  function stepFace(by: number) {
    if (faces > 0) set({ [keys.face]: (face + by + faces) % faces });
  }

  function stepHair(by: number) {
    if (hairs > 0) set({ [keys.hair]: ((hair + 1 + by + hairs + 1) % (hairs + 1)) - 1 });
  }
</script>

{#if session.person.skins.length}
  <span class="plab">Skin<em class="scope">{scope}</em></span>
  <div class="chips skin" role="radiogroup" aria-label="Skin">
    {#each session.person.skins as tone (tone.id)}
      <button type="button" role="radio" aria-checked={skin === tone.id} aria-label={tone.name || tone.id} title={tone.name || tone.id}
        class:on={skin === tone.id} style:--chip={tone.colour} disabled={studio.locked} onclick={() => set({ [keys.skin]: tone.id })}></button>
    {/each}
  </div>
  {#if skinName}<p class="quiet">{skinName}</p>{/if}
{/if}
{#if faces > 1}
  <div class="carrow">
    <span>Face {face + 1} of {faces}</span>
    <div class="seg">
      <button type="button" aria-label="Face before" disabled={studio.locked} onclick={() => stepFace(-1)}>Before</button>
      <button type="button" aria-label="Face after" disabled={studio.locked} onclick={() => stepFace(1)}>Next</button>
    </div>
  </div>
{/if}
<div class="carrow">
  <span>{hair < 0 ? 'No hair' : hairs ? `Hair ${hair + 1} of ${hairs}` : `Hair ${hair + 1}`}</span>
  <div class="seg">
    <button type="button" aria-label="Hair before" disabled={studio.locked || !hairs} onclick={() => stepHair(-1)}>Before</button>
    <button type="button" aria-label="Hair after" disabled={studio.locked || !hairs} onclick={() => stepHair(1)}>Next</button>
  </div>
</div>
<p class="quiet">Hair shows with masks, hats, glasses and earrings. Step back from Hair 1 for no hair.</p>
{#if session.person.hairColours.length}
  <span class="plab">Hair colour<em class="scope">{scope}</em></span>
  <div class="chips hair" role="radiogroup" aria-label="Hair colour">
    {#each session.person.hairColours as tint (tint.id)}
      <button type="button" role="radio" aria-checked={hairColour === tint.id} aria-label="Hair colour {tint.id + 1}"
        class:on={hairColour === tint.id} style:--chip={tint.colour} disabled={studio.locked} onclick={() => set({ [keys.hairColour]: tint.id })}></button>
    {/each}
  </div>
{/if}
