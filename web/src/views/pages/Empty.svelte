<script lang="ts">
  import Icon from '../components/Icon.svelte';

  let {
    icon = '',
    title,
    text,
    action = '',
    run,
  }: { icon?: string; title: string; text: string; action?: string; run?: () => void } = $props();
</script>

<div class="pg-empty">
  {#if icon}<span class="pg-emptyicon"><Icon name={icon} /></span>{/if}
  <b>{title}</b>
  <p>{text}</p>
  {#if action && run}<button type="button" class="second" onclick={run}>{action}</button>{/if}
</div>
