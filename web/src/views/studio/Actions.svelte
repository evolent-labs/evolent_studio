<script lang="ts">
  import { session, shot, studio } from '../../stores';
</script>

<button type="button" class="reset" onclick={() => studio.reset()}>Reset</button>
<button type="button" class="second" disabled={!!session.block || shot.testing} onclick={() => shot.take()}>{shot.testing ? 'Taking photo' : 'Test shot'}</button>
<button type="button" class="savebtn accent" title="The next photos are taken like this" onclick={() => studio.save()}>{studio.saved ? 'Saved' : 'Save'}</button>
