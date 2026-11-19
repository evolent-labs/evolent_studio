<script lang="ts">
  import { KIND_ICONS, type SubjectKind } from '../../stores';
  import Icon from '../components/Icon.svelte';
  import Painted from '../components/Painted.svelte';
  import Picture from '../components/Picture.svelte';

  let {
    kind,
    name,
    version,
    ready,
    icon,
    onsize,
  }: { kind: SubjectKind; name: string; version?: number; ready: boolean; icon?: string; onsize?: (w: number, h: number) => void } = $props();
</script>

<span class="pg-thumb" class:blank={!ready}>
  {#if !ready}
    <Icon name={icon || KIND_ICONS[kind]} />
  {:else if kind === 'vehicle'}
    {#key `${name}:${version}`}<Painted model={name} {version} {onsize} />{/key}
  {:else}
    {#key `${name}:${version}`}<Picture {kind} {name} {version} {onsize} />{/key}
  {/if}
</span>
