<script lang="ts">
  let {
    options,
    value,
    onpick,
  }: { options: { id: string; label: string; count?: number | string; red?: boolean }[]; value: string; onpick: (id: string) => void } = $props();
</script>

<div class="pg-tabs">
  {#each options as option (option.id)}
    <button type="button" class="pg-tab" class:on={value === option.id} onclick={() => onpick(option.id)}>
      <span>{option.label}</span>
      {#if option.count !== undefined && option.count !== ''}<em class:red={option.red}>{option.count}</em>{/if}
    </button>
  {/each}
</div>
