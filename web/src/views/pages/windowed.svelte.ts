export class Windowed {
  top = $state(0);
  height = $state(600);

  #pitch: number;
  #count: () => number;
  #columns: () => number;

  constructor(pitch: number, count: () => number, columns: () => number = () => 1) {
    this.#pitch = pitch;
    this.#count = count;
    this.#columns = columns;
  }

  lines = $derived.by(() => Math.ceil(this.#count() / Math.max(1, this.#columns())));
  firstLine = $derived.by(() => Math.max(0, Math.floor(this.top / this.#pitch) - 4));
  lastLine = $derived.by(() => Math.min(this.lines, Math.ceil((this.top + this.height) / this.#pitch) + 4));
  from = $derived.by(() => this.firstLine * Math.max(1, this.#columns()));
  to = $derived.by(() => Math.min(this.#count(), this.lastLine * Math.max(1, this.#columns())));
  before = $derived.by(() => this.firstLine * this.#pitch);
  after = $derived.by(() => (this.lines - this.lastLine) * this.#pitch);

  scroll = (event: Event) => {
    this.top = (event.currentTarget as HTMLElement).scrollTop;
  };
}
