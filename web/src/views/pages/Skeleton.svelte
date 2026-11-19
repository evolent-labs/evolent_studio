<script lang="ts">
  let { text }: { text: string } = $props();

  const WIDTHS = [70, 52, 64, 46, 58, 40];
</script>

<div class="pg-loadline"><span class="spin"></span><span>{text}</span></div>
<div class="pg-grid">
  {#each WIDTHS as width, i (i)}
    <div class="pg-tile pg-skel"><span class="pg-well"></span><span class="pg-skelline" style="width:{width}%"></span><span class="pg-skelline short"></span></div>
  {/each}
</div>
