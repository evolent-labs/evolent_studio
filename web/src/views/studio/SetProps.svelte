<script lang="ts">
  import { studio, DEFAULTS, type BandsAt, type Settings } from '../../stores';
  import Range from '../components/Range.svelte';
  import ColourPicker from '../components/ColourPicker.svelte';

  type SetLook = Pick<Settings, 'setWall' | 'setRoom' | 'setBands' | 'setBandsAt' | 'setBandColour' | 'setBandPower' | 'setPool' | 'setPoolColour'>;

  const LOOKS: [string, string, SetLook][] = [
    ['dark', 'Dark showroom', { setWall: '#18181d', setRoom: 0, setBands: 2, setBandsAt: 'above', setBandColour: '#ffffff', setBandPower: 80, setPool: 45, setPoolColour: '#ffffff' }],
    ['white', 'White studio', { setWall: '#f4f4f5', setRoom: 100, setBands: 2, setBandsAt: 'above', setBandColour: '#ffffff', setBandPower: 60, setPool: 0, setPoolColour: '#ffffff' }],
    ['neon', 'Neon', { setWall: '#0c0b16', setRoom: 0, setBands: 4, setBandsAt: 'sides', setBandColour: '#ff2d95', setBandPower: 90, setPool: 35, setPoolColour: '#7c3aed' }],
    ['sunset', 'Sunset', { setWall: '#2a1912', setRoom: 30, setBands: 3, setBandsAt: 'behind', setBandColour: '#ffb36b', setBandPower: 85, setPool: 40, setPoolColour: '#ff8a3d' }],
  ];
  const PLACES: [BandsAt, string][] = [
    ['above', 'Above'],
    ['sides', 'Sides'],
    ['behind', 'Behind'],
  ];

  const settings = $derived(studio.settings);
  const isOn = (look: SetLook) => Object.entries(look).every(([key, value]) => settings[key as keyof Settings] === value);
  const swatch = (look: SetLook) => `radial-gradient(circle at 50% 80%, ${look.setPoolColour}55, transparent 55%), ${look.setWall}`;
</script>

<span class="plab">Set style</span>
<div class="tiles">
  {#each LOOKS as [key, label, look] (key)}
    <button type="button" class="tile" class:on={isOn(look)} onclick={() => studio.change(look, true)}>
      <span class="thumb setlook" style:background={swatch(look)}>
        {#each Array.from({ length: look.setBands }, (_, index) => index) as index (index)}
          <i class="band {look.setBandsAt}" style:--band={look.setBandColour} style:--at="{((index + 1) / (look.setBands + 1)) * 100}%"></i>
        {/each}
      </span>
      <span class="tname">{label}</span>
    </button>
  {/each}
</div>
<span class="plab">Walls</span>
<ColourPicker label="Wall colour" value={settings.setWall} onchange={(setWall) => studio.change({ setWall }, true)} />
<div class="sliders">
  <Range label="Room light" value={settings.setRoom} base={DEFAULTS.setRoom} min={0} max={100} text={settings.setRoom ? `${settings.setRoom}%` : 'Off'} onchange={(setRoom) => studio.change({ setRoom }, true)} />
</div>
<span class="plab">Light bands</span>
<div class="carrow">
  <span>How many</span>
  <div class="seg">
    {#each [0, 1, 2, 3, 4] as count (count)}
      <button type="button" class:on={settings.setBands === count} onclick={() => studio.change({ setBands: count }, true)}>{count}</button>
    {/each}
  </div>
</div>
{#if settings.setBands > 0}
  <div class="carrow">
    <span>Where</span>
    <div class="seg">
      {#each PLACES as [id, label] (id)}
        <button type="button" class:on={settings.setBandsAt === id} onclick={() => studio.change({ setBandsAt: id }, true)}>{label}</button>
      {/each}
    </div>
  </div>
  <ColourPicker label="Band colour" value={settings.setBandColour} onchange={(setBandColour) => studio.change({ setBandColour }, true)} />
  <div class="sliders">
    <Range label="Band brightness" value={settings.setBandPower} base={DEFAULTS.setBandPower} min={0} max={100} text="{settings.setBandPower}%" onchange={(setBandPower) => studio.change({ setBandPower }, true)} />
  </div>
{/if}
<span class="plab">Floor light</span>
<div class="sliders">
  <Range label="Brightness" value={settings.setPool} base={DEFAULTS.setPool} min={0} max={100} text={settings.setPool ? `${settings.setPool}%` : 'Off'} onchange={(setPool) => studio.change({ setPool }, true)} />
</div>
{#if settings.setPool > 0}
  <ColourPicker label="Floor light colour" value={settings.setPoolColour} onchange={(setPoolColour) => studio.change({ setPoolColour }, true)} />
{/if}
