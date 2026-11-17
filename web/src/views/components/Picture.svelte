<script lang="ts">
  import { imageFor } from '../../lib/photos';

  let {
    kind,
    name,
    version,
    onsize,
  }: { kind: string; name: string; version?: number; onsize?: (w: number, h: number) => void } = $props();

  let image = $state('');
  let seen = $state(false);
  let el: HTMLImageElement;

  $effect(() => {
    const observer = new IntersectionObserver((entries) => {
      if (entries.some((entry) => entry.isIntersecting)) {
        seen = true;
        observer.disconnect();
      }
    });
    observer.observe(el);
    return () => observer.disconnect();
  });

  $effect(() => {
    if (!seen) return;

    let live = true;

    imageFor(kind, name, version).then((found) => {
      if (found && live) image = found;
    });

    return () => (live = false);
  });

  function loaded() {
    onsize?.(el.naturalWidth, el.naturalHeight);
  }
</script>

<img bind:this={el} src={image || undefined} alt="" style:visibility={image ? 'visible' : 'hidden'} onload={loaded} />
