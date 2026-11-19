<script lang="ts">
  import { queue } from '../../stores';
  import { queueView } from './queue.svelte';
  import Icon from '../components/Icon.svelte';
  import Thumb from './Thumb.svelte';

  const run = $derived(queue.state!);
  const current = $derived(queueView.current);
</script>

<section class="pg-strip" class:running={run.status === 'running'}>
  {#if run.status !== 'done'}
    <span class="pg-stripwell">
      {#if current}<Thumb kind={current.kind} name={current.code} version={current.version} ready={current.ready} />{/if}
    </span>
    <div class="pg-striptxt">
      <span>{queueView.label}</span>
      <b title={current?.name}>{current?.name}</b>
      <div class="pg-prog">
        <div class="bar" class:paused={queueView.paused}><i style="width:{queueView.percent}%"></i></div>
        <span>{run.done || 0} of {run.total}</span>
      </div>
    </div>
    <button type="button" class="sq" aria-label={queueView.paused ? 'Resume' : 'Pause'} title={queueView.paused ? 'Resume' : 'Pause'} onclick={() => queueView.toggle()}>
      <Icon name={queueView.paused ? 'play' : 'pause'} />
    </button>
    <button type="button" class="sq stop" aria-label="Stop queue" title="Stop queue" onclick={() => queue.act('stop')}><Icon name="stop" /></button>
  {:else}
    <span class="pg-stripwell done"><Icon name="check" /></span>
    <div class="pg-striptxt">
      <b>Queue finished</b>
      <div class="chips">
        <span class="okchip">{run.ok} done</span>
        {#if run.fail > 0}<span class="failchip">{run.fail} failed</span>{/if}
      </div>
    </div>
    {#if run.fail > 0}<button type="button" class="second" onclick={() => queue.act('retry')}>Retry failed</button>{/if}
    <button type="button" class="pg-dismiss" aria-label="Clear" title="Clear" onclick={() => queue.act('dismiss')}><Icon name="close" /></button>
  {/if}
</section>
