<script lang="ts">
  import { session, queue, KIND_NAMES } from '../../stores';
  import { queueView } from './queue.svelte';
  import Icon from '../components/Icon.svelte';
  import Thumb from './Thumb.svelte';
  import Empty from './Empty.svelte';

  const run = $derived(queueView.run);
  const current = $derived(queueView.current);
</script>

<div class="pg-body pg-scroll pg-queue">
  {#if !run}
    <Empty icon="list" title="Queue is empty" text="Select vehicles in the list and press Photograph. Progress shows up here."
      action="Open vehicle list" run={() => (session.tab = 'vehicles')} />
  {:else if run.status !== 'done'}
    <div class="pg-card pg-hero" class:running={run.status === 'running'}>
      <span class="pg-well">
        {#if current}<Thumb kind={current.kind} name={current.code} version={current.version} ready={current.ready} />{/if}
      </span>
      <div class="pg-heroinfo">
        <div class="pg-titles big">
          <span>{queueView.label}</span>
          <b title={current?.name}>{current?.name}</b>
        </div>
        <div class="chips">
          {#if current}<span class="chip code">{current.code}</span>{/if}
          {#if !queueView.waiting}
            <span class="chip">Layer {queueView.layer} of {queueView.steps}</span>
            <span class="chip">{queueView.layerLabel}</span>
          {/if}
        </div>
        <div class="pg-prog">
          <div class="bar" class:paused={queueView.paused}><i style="width:{queueView.percent}%"></i></div>
          <span>{run.done || 0} of {run.total}</span>
        </div>
        <div class="pg-acts fill">
          <button type="button" class="second" onclick={() => queueView.toggle()}>
            <Icon name={queueView.paused ? 'play' : 'pause'} /><span>{queueView.paused ? 'Resume' : 'Pause'}</span>
          </button>
          <button type="button" class="second pg-danger" onclick={() => queue.act('stop')}><Icon name="stop" /><span>Stop queue</span></button>
        </div>
      </div>
    </div>
    <div class="pg-section"><b>Up next</b><span>{queueView.left} left</span></div>
    <div class="pg-grid">
      {#each queueView.next as item, i (item.key)}
        <div class="pg-tile pg-mini">
          <span class="pg-well">
            <Thumb kind={item.kind} name={item.code} version={item.version} ready={item.ready} />
            <span class="pg-pos">{(run.done || 0) + i + 2}</span>
            <span class="tag queued">Queued</span>
          </span>
          <span class="pg-thead"><span class="pg-tname" title={item.name}>{item.name}</span></span>
          <span class="pg-tsub">
            {#if item.kind !== 'prop'}<span class="code" title={item.code}>{item.code}</span>{/if}
            <span class="pg-tnote" class:right={item.kind !== 'prop'}>{KIND_NAMES[item.kind]}</span>
          </span>
        </div>
      {/each}
    </div>
  {:else}
    <div class="pg-card pg-result">
      <div class="pg-titles big">
        <b>Queue finished</b>
        <span>{run.fail > 0 ? 'Some photos did not work. Retry them or clear the queue.' : 'Every photo was taken.'}</span>
      </div>
      <div class="pg-stats">
        <div><span>Done</span><b class="ok">{run.ok}</b></div>
        <div><span>Failed</span><b class:bad={run.fail > 0}>{run.fail}</b></div>
      </div>
      <div class="pg-acts fill">
        {#if run.fail > 0}<button type="button" class="accent pg-go" onclick={() => queue.act('retry')}><Icon name="retake" /><span>Retry failed</span></button>{/if}
        <button type="button" class="second" onclick={() => queue.act('dismiss')}>Clear</button>
      </div>
    </div>
    {#if run.fail > 0}
      <div class="pg-section"><b>Failed</b><span>{run.fail} to retry</span></div>
      <div class="pg-grid">
        {#each queueView.failed as item (item.key)}
          <div class="pg-tile pg-mini">
            <span class="pg-well">
              <span class="pg-why"><Icon name="warn" /><span>{item.error}</span></span>
              <span class="tag failed">Failed</span>
            </span>
            <span class="pg-thead"><span class="pg-tname" title={item.name}>{item.name}</span></span>
            <span class="pg-tsub">
            {#if item.kind !== 'prop'}<span class="code" title={item.code}>{item.code}</span>{/if}
            <span class="pg-tnote" class:right={item.kind !== 'prop'}>{KIND_NAMES[item.kind]}</span>
          </span>
          </div>
        {/each}
      </div>
    {/if}
  {/if}
</div>
