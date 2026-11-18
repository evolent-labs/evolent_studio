<script lang="ts">
  import { studio } from '../../stores';
  import Icon from '../components/Icon.svelte';
</script>

<button type="button" class="x" aria-label="Undo" title="Undo (Ctrl+Z)" disabled={!studio.canUndo} onclick={() => studio.undo()}><Icon name="undo" /></button>
<button type="button" class="x" aria-label="Redo" title="Redo (Ctrl+Y)" disabled={!studio.canRedo} onclick={() => studio.redo()}><Icon name="redo" /></button>
