<script lang="ts" generics="Value">
  import Icon from './Icon.svelte';

  let {
    label,
    value,
    options,
    onchange,
  }: { label: string; value: Value; options: { value: Value; label: string }[]; onchange: (value: Value) => void } = $props();

  let open = $state(false);
  let el: HTMLDivElement;
  const current = $derived(options.find((option) => option.value === value));

  function pick(picked: Value) {
    open = false;
    if (picked !== value) onchange(picked);
  }

  function away(event: PointerEvent) {
    if (open && !el.contains(event.target as Node)) open = false;
  }
</script>

<svelte:window onpointerdown={away} />

<div class="dropdown" class:open bind:this={el}>
  <button type="button" class="droppick" aria-label={label} aria-expanded={open} onclick={() => (open = !open)}>
    <span>{current?.label || label}</span>
    <span class="chev"><Icon name="back" /></span>
  </button>
  {#if open}
    <div class="droplist">
      {#each options as option (option.label)}
        <button type="button" class:on={option.value === value} onclick={() => pick(option.value)}>{option.label}</button>
      {/each}
    </div>
  {/if}
</div>
