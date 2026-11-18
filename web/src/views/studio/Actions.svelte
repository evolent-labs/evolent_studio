<script lang="ts">
  import { session, shot, studio } from '../../stores';
  import Icon from '../components/Icon.svelte';
</script>

<button type="button" class="reset" onclick={() => studio.reset()}>Reset</button>
<button type="button" class="second testbtn" disabled={!!session.block || shot.testing} onclick={() => shot.take()}>
  <Icon name="camera" /><span>{shot.testing ? 'Taking photo' : 'Test shot'}</span>
</button>
<button type="button" class="savebtn accent" title="The next photos are taken like this" onclick={() => studio.save()}>
  <Icon name="check" /><span>{studio.saved ? 'Saved' : 'Save'}</span>
</button>
