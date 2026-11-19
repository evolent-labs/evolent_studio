<script lang="ts">
  import { session, studio, DEFAULTS } from '../../stores';

  const NAMES: Record<string, string> = { neutral: 'Neutral', happy: 'Happy', angry: 'Angry', serious: 'Serious', pained: 'Pained' };
  const FACES: Record<string, string> = {
    neutral: 'M9 15.5h6',
    happy: 'M8.5 14.5a4 4 0 0 0 7 0',
    angry: 'M8.5 16a4 4 0 0 1 7 0M7.5 8.2l3 1.3M16.5 8.2l-3 1.3',
    serious: 'M9 15.5h6M7.5 8.5h3M13.5 8.5h3',
    pained: 'M8.5 15l1.75 1 1.75-1 1.75 1 1.75-1M7.5 9.5l3-1.3M16.5 9.5l-3-1.3',
  };
  const label = (id: string) => NAMES[id] || id.charAt(0).toUpperCase() + id.slice(1);
</script>

<div class="tiles faces">
  {#each session.expressions as expression (expression)}
    <button type="button" class="tile" class:on={studio.settings.expression === expression} disabled={studio.locked}
      onclick={() => studio.change({ expression }, true)}>
      <span class="thumb sky">
        <svg class="s" viewBox="0 0 24 24">
          <circle cx="12" cy="12" r="8.5"></circle>
          <path d="M9.2 11v.01M14.8 11v.01"></path>
          <path d={FACES[expression] || FACES.neutral}></path>
        </svg>
      </span>
      <span class="tname">{label(expression)}{#if expression === DEFAULTS.expression}<i class="usual" title="Default"></i>{/if}</span>
    </button>
  {/each}
</div>
