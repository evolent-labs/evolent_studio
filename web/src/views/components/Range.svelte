<script lang="ts">
  import Icon from './Icon.svelte';

  let {
    label,
    value,
    min,
    max,
    step = 1,
    text,
    base,
    note,
    onchange,
  }: {
    label: string;
    value: number;
    min: number;
    max: number;
    step?: number;
    text?: string;
    base?: number;
    note?: string;
    onchange: (value: number) => void;
  } = $props();

  const share = (at: number) => (Math.max(min, Math.min(max, at)) - min) / (max - min || 1);
  const moved = $derived(base !== undefined && value !== base);

  function reset(event: MouseEvent) {
    event.preventDefault();
    if (base !== undefined) onchange(base);
  }
</script>

<label>
  <span class="h">
    <span>{label}{#if note}<em class="scope">{note}</em>{/if}</span>
    <span>
      {#if moved}<button type="button" class="todefault" aria-label="Back to the default" title="Back to the default" onclick={reset}><Icon name="retake" /></button>{/if}
      {text ?? value}
    </span>
  </span>
  <span class="track">
    {#if base !== undefined}<i class="tick" style:--at={share(base)}></i>{/if}
    <input type="range" {min} {max} {step} {value} style:--pct="{share(value) * 100}%" oninput={(e) => onchange(+(e.currentTarget as HTMLInputElement).value)} />
  </span>
</label>
