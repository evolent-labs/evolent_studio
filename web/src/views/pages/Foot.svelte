<script lang="ts">
  import Icon from '../components/Icon.svelte';

  let {
    count,
    cta,
    disabled,
    onclear,
    onstart,
  }: { count: number; cta: string; disabled: boolean; onclear: () => void; onstart: () => void } = $props();
</script>

<footer class="foot pg-foot">
  {#if count > 0}
    <span class="pg-selcount">{count} selected</span>
    <button type="button" class="pg-clear" onclick={onclear}>Clear</button>
  {/if}
  <button type="button" class="pg-cta accent" {disabled} onclick={onstart}>
    <Icon name="camera" />
    <span>{cta}</span>
  </button>
</footer>
