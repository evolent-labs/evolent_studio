<script lang="ts" module>
  const path = (...lines: string[]) => lines.map((line) => `<path d="${line}"></path>`).join('');
  const circle = (cx: number, cy: number, r: number) => `<circle cx="${cx}" cy="${cy}" r="${r}"></circle>`;
  const rect = (x: number, y: number, w: number, h: number, rx: number) =>
    `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${rx}"></rect>`;

  function cog() {
    const at = (radius: number, degrees: number) => {
      const turn = (degrees * Math.PI) / 180;
      return `${(12 + radius * Math.cos(turn)).toFixed(2)} ${(12 + radius * Math.sin(turn)).toFixed(2)}`;
    };
    const points: string[] = [];

    for (let tooth = 0; tooth < 8; tooth++) {
      const middle = tooth * 45;
      points.push(at(6.6, middle - 15), at(9.2, middle - 9), at(9.2, middle + 9), at(6.6, middle + 15));
    }

    return `M${points.join('L')}Z`;
  }

  const RAYS = 'M12 2.8V5M12 19v2.2M2.8 12H5M19 12h2.2M5.5 5.5 7 7M17 17l1.5 1.5M5.5 18.5 7 17M17 7l1.5-1.5';

  const ICONS: Record<string, string> = {
    car: path(
      'M3 16v-3.2l2-4.6A2 2 0 0 1 6.8 7h10.4a2 2 0 0 1 1.8 1.2l2 4.6V16a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1z',
      'M3.4 12.5h17.2M6.5 17v1.5M17.5 17v1.5M6.6 14.7h1M16.4 14.7h1',
    ),
    box: path('M12 3.5 20 7.5v9l-8 4-8-4v-9z', 'M4 7.5l8 4 8-4M12 11.5v9'),
    shirt: path('M9 4 4 6.8l1.8 3.8L8 9.6V20h8V9.6l2.2 1L20 6.8 15 4a3 3 0 0 1-6 0z'),
    camera: path('M4 8.5h3l1.5-2.5h7L17 8.5h3a1 1 0 0 1 1 1V18a1 1 0 0 1-1 1H4a1 1 0 0 1-1-1V9.5a1 1 0 0 1 1-1z') + circle(12, 13.5, 3.2),
    pin: path('M12 21s6.5-5.8 6.5-10.8a6.5 6.5 0 0 0-13 0C5.5 15.2 12 21 12 21z') + circle(12, 10, 2.3),
    grid: rect(4, 4, 6.5, 6.5, 1.5) + rect(13.5, 4, 6.5, 6.5, 1.5) + rect(4, 13.5, 6.5, 6.5, 1.5) + rect(13.5, 13.5, 6.5, 6.5, 1.5),
    list: path('M9 6.5h11M9 12h11M9 17.5h11M4.5 6.5h.01M4.5 12h.01M4.5 17.5h.01'),
    close: path('M6 6l12 12M18 6 6 18'),
    check: path('M5 12.5l4.5 4.5L19 7'),
    search: circle(10.5, 10.5, 6) + path('M15 15l5 5'),
    plus: path('M12 5v14M5 12h14'),
    minus: path('M5 12h14'),
    warn: path('M12 4 21 19.5H3z', 'M12 10v4.5M12 17.2v.01'),
    pause: path('M9 6v12M15 6v12'),
    play: path('M8 5.5v13l10.5-6.5z'),
    stop: rect(6, 6, 12, 12, 2),
    lock: rect(5, 10.5, 14, 9.5, 1.5) + path('M8 10.5V8a4 4 0 0 1 8 0v2.5'),
    mouse: rect(7.5, 3.5, 9, 17, 4.5) + path('M12 7.5v3'),
    back: path('M15 5l-7 7 7 7'),
    retake: path('M20 12a8 8 0 1 1-2.6-5.9', 'M20 4.5v4h-4'),
    bulb: path('M9 18h6M10 21h4', 'M12 3a6 6 0 0 0-3.6 10.8c.8.6 1.3 1.5 1.3 2.7h4.6c0-1.2.5-2.1 1.3-2.7A6 6 0 0 0 12 3z'),
    text: path('M5 7V5h14v2M12 5v14M9 19h6'),
    floor: `<ellipse cx="12" cy="16.5" rx="8" ry="2.8"></ellipse>` + path('M7.5 13.5V8h9v5.5'),
    image: rect(3.5, 4.5, 17, 15, 2) + path('M3.5 16l5-5 4.5 4.5 2.5-2.5 5 5') + circle(15.5, 9, 1.5),
    picture: rect(4, 4, 16, 16, 2) + path('M4 15.5l4-4 3.5 3.5 2.5-2.5 6 6') + circle(9, 9, 1.5),
    eye: path('M2.5 12S6 5.5 12 5.5 21.5 12 21.5 12 18 18.5 12 18.5 2.5 12 2.5 12z') + circle(12, 12, 3),
    eyeoff: path(
      'M4 4l16 16',
      'M9.9 6A9.6 9.6 0 0 1 12 5.5c6 0 9.5 6.5 9.5 6.5a16 16 0 0 1-2.8 3.6M16.2 17.3A8.8 8.8 0 0 1 12 18.5C6 18.5 2.5 12 2.5 12a16.5 16.5 0 0 1 4.1-4.7',
    ),
    undo: path('M8 6 4 10l4 4', 'M4 10h10.5a5 5 0 0 1 0 10H11'),
    redo: path('M16 6l4 4-4 4', 'M20 10H9.5a5 5 0 0 0 0 10H13'),
    copy: rect(8.5, 8.5, 12, 12, 1.5) + path('M15.5 8.5V5A1.5 1.5 0 0 0 14 3.5H5A1.5 1.5 0 0 0 3.5 5v9A1.5 1.5 0 0 0 5 15.5h3.5'),
    frame: path('M7 3v14h14M3 7h14v14'),
    layers: path('M12 3.5 21 8l-9 4.5L3 8z', 'M3 12l9 4.5 9-4.5M3 16l9 4.5 9-4.5'),
    gear: circle(12, 12, 3) + path(cog()),
    link: path('M10 14a4 4 0 0 0 5.7 0l3-3A4 4 0 0 0 13 5.3l-1 1', 'M14 10a4 4 0 0 0-5.7 0l-3 3a4 4 0 0 0 5.7 5.7l1-1'),
    upload: path('M12 15.5v-11M7.5 8.5l4.5-4 4.5 4', 'M4.5 15.5v3A1.5 1.5 0 0 0 6 20h12a1.5 1.5 0 0 0 1.5-1.5v-3'),
    trash: path('M4.5 7h15M9.5 7V5a1 1 0 0 1 1-1h3a1 1 0 0 1 1 1v2', 'M6.5 7l.8 12a1.5 1.5 0 0 0 1.5 1.4h6.4a1.5 1.5 0 0 0 1.5-1.4l.8-12'),
    sun: circle(12, 12, 4) + path(RAYS),
    soft: circle(12, 12, 4) + `<circle class="dashed" cx="12" cy="12" r="8.2"></circle>`,
    folder: path('M3.5 7A1.5 1.5 0 0 1 5 5.5h4.2l2 2.5H19a1.5 1.5 0 0 1 1.5 1.5V17a1.5 1.5 0 0 1-1.5 1.5H5A1.5 1.5 0 0 1 3.5 17z'),
    cloudy: path('M7 18.5h10a4 4 0 0 0 .5-8 5.5 5.5 0 0 0-10.6-1A4.5 4.5 0 0 0 7 18.5z'),
  };
  const SOLID = new Set(['play', 'stop']);
</script>

<script lang="ts">
  let { name }: { name: string } = $props();
</script>

<svg class={SOLID.has(name) ? 'solid' : 's'} viewBox="0 0 24 24">{@html ICONS[name] || ''}</svg>
