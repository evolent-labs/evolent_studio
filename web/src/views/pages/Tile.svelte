<script lang="ts">
  import type { Status, SubjectKind } from '../../stores';
  import { STATUS } from './format';
  import Icon from '../components/Icon.svelte';
  import Thumb from './Thumb.svelte';

  let {
    kind,
    name,
    version,
    ready,
    status,
    error,
    on,
    title,
    code = '',
    note,
    mono = false,
    beside = false,
    onclick,
  }: {
    kind: SubjectKind;
    name: string;
    version?: number;
    ready: boolean;
    status: Status;
    error: string;
    on: boolean;
    title: string;
    code?: string;
    note: string;
    mono?: boolean;
    beside?: boolean;
    onclick: () => void;
  } = $props();
</script>

<button type="button" class="pg-tile" class:on {onclick}>
  <span class="pg-well">
    {#if status === 'failed' && error}
      <span class="pg-why"><Icon name="warn" /><span>{error}</span></span>
    {:else}
      <Thumb {kind} {name} {version} {ready} icon={status === 'failed' ? 'warn' : undefined} />
    {/if}
    <span class="box" class:on>{#if on}<Icon name="check" />{/if}</span>
    <span class="tag {status}">{STATUS[status]}</span>
  </span>
  <span class="pg-thead">
    <span class="pg-tname" class:mono {title}>{title}</span>
    {#if code && beside}<span class="code">{code}</span>{/if}
  </span>
  <span class="pg-tsub">
    {#if code && !beside}<span class="code">{code}</span>{/if}
    <span class="pg-tnote" title={note}>{note}</span>
  </span>
</button>
