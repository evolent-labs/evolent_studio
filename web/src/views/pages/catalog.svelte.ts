import { fleet, props, queue, session, type Status } from '../../stores';
import { owners } from './format';

export type CatalogRow = {
  id: string;
  name: string;
  note: string;
  error: string;
  status: Status;
  updatedAt?: number;
  sizeKb?: number;
};

export type EmptyState = { title: string; text: string; action?: string; run?: () => void };

type Words = {
  many: string;
  search: string;
  loading: string;
  add: string;
  addTitle: string;
  addHint: string;
};

abstract class Catalog {
  abstract kind: 'vehicle' | 'prop';
  abstract words: Words;
  abstract filters: [string, string][];
  abstract rows: CatalogRow[];
  abstract loading: boolean;
  abstract filter: string;
  abstract search: string;
  abstract counts: Record<string, number>;
  abstract selectedIds: string[];
  abstract addOpen: boolean;
  abstract addCode: string;
  abstract addErr: string;
  abstract firstRun: boolean;
  abstract empty: EmptyState | null;

  abstract isOn(id: string): boolean;
  abstract toggle(id: string): void;
  abstract selectVisible(on: boolean): void;
  abstract selectMissing(): void;
  abstract selectOwned(): void;
  abstract clear(): void;
  abstract start(): void;
  abstract add(): void;

  get count() {
    return this.selectedIds.length;
  }

  get allChecked() {
    return this.rows.length > 0 && this.rows.every((row) => this.isOn(row.id));
  }

  get disabled() {
    return this.count === 0 || !!session.block;
  }

  get cta() {
    if (this.count === 0) return `Select ${this.words.many} to photograph`;
    return queue.active ? `Add ${this.count} to queue` : `Photograph ${this.count} selected`;
  }

  toggleAdd() {
    this.addOpen = !this.addOpen;
    this.addErr = '';
  }

  addFromSearch() {
    this.addOpen = true;
    this.addCode = this.search.trim();
    this.addErr = '';
  }
}

class VehicleCatalog extends Catalog {
  kind = 'vehicle' as const;
  words: Words = {
    many: 'vehicles',
    search: 'Search name or spawn code',
    loading: 'Loading vehicles from the server',
    add: 'Add addon',
    addTitle: 'Add a vehicle that is not in the framework list',
    addHint: 'Spawn code',
  };
  filters: [string, string][] = [
    ['all', 'All'],
    ['owned', 'Owned'],
    ['missing', 'Missing'],
    ['ready', 'Ready'],
    ['failed', 'Failed'],
  ];

  rows = $derived(
    fleet.rows.map((vehicle): CatalogRow => {
      const status = fleet.statusOf(vehicle);

      return {
        id: vehicle.id,
        name: vehicle.name,
        note: owners(vehicle.owned),
        error: status === 'failed' ? vehicle.error || '' : '',
        status,
        updatedAt: vehicle.updatedAt,
        sizeKb: vehicle.sizeKb,
      };
    }),
  );

  get loading() {
    return fleet.loading;
  }

  get filter() {
    return fleet.filter;
  }

  set filter(value: string) {
    fleet.filter = value as typeof fleet.filter;
  }

  get search() {
    return fleet.search;
  }

  set search(value: string) {
    fleet.search = value;
  }

  get counts() {
    return fleet.counts as Record<string, number>;
  }

  get selectedIds() {
    return fleet.selected;
  }

  get addOpen() {
    return fleet.addonOpen;
  }

  set addOpen(value: boolean) {
    fleet.addonOpen = value;
  }

  get addCode() {
    return fleet.addonCode;
  }

  set addCode(value: string) {
    fleet.addonCode = value;
  }

  get addErr() {
    return fleet.addonErr;
  }

  set addErr(value: string) {
    fleet.addonErr = value;
  }

  get firstRun() {
    return fleet.firstRun;
  }

  get empty(): EmptyState | null {
    if (fleet.loading || fleet.rows.length) return null;

    if (fleet.search.trim() && fleet.filter !== 'all') {
      return {
        title: `No vehicles in this list match "${fleet.search}"`,
        text: 'It may be in another list. Search every vehicle to find it.',
        action: 'Search all vehicles',
        run: () => (fleet.filter = 'all'),
      };
    }

    if (fleet.search.trim()) {
      return {
        title: `No vehicles match "${fleet.search}"`,
        text: 'Check the spelling. If it is an addon car, add it with its spawn code.',
        action: `Add ${fleet.search} as addon`,
        run: () => this.addFromSearch(),
      };
    }

    return {
      title: 'Nothing in this list',
      text: 'No vehicle fits this filter right now. Pick All to see every vehicle.',
      action: 'Show all',
      run: () => (fleet.filter = 'all'),
    };
  }

  isOn(id: string) {
    return !!fleet.sel[id];
  }

  toggle(id: string) {
    fleet.toggle(id);
  }

  selectVisible(on: boolean) {
    fleet.selectVisible(on);
  }

  selectMissing() {
    fleet.selectWhere((vehicle) => vehicle.status === 'missing');
  }

  selectOwned() {
    fleet.filter = 'owned';
    fleet.selectWhere((vehicle) => vehicle.owned > 0);
  }

  clear() {
    fleet.clearSel();
  }

  start() {
    fleet.start();
  }

  add() {
    fleet.addAddon();
  }
}

class PropCatalog extends Catalog {
  kind = 'prop' as const;
  words: Words = {
    many: 'props',
    search: 'Search model name',
    loading: 'Loading props from the server',
    add: 'Add prop',
    addTitle: 'Add any object model, a game prop or one of your own',
    addHint: 'Model name, e.g. prop_bench_01a',
  };
  filters: [string, string][] = [
    ['all', 'All'],
    ['missing', 'Missing'],
    ['ready', 'Ready'],
    ['failed', 'Failed'],
  ];
  firstRun = false;

  rows = $derived(
    props.rows.map((prop): CatalogRow => {
      const status = props.statusOf(prop);

      return {
        id: prop.id,
        name: prop.id,
        note: prop.added ? 'Added in the menu' : 'From config.lua',
        error: status === 'failed' ? prop.error || '' : '',
        status,
        updatedAt: prop.updatedAt,
        sizeKb: prop.sizeKb,
      };
    }),
  );

  get loading() {
    return props.loading;
  }

  get filter() {
    return props.filter;
  }

  set filter(value: string) {
    props.filter = value as typeof props.filter;
  }

  get search() {
    return props.search;
  }

  set search(value: string) {
    props.search = value;
  }

  get counts() {
    return props.counts as Record<string, number>;
  }

  get selectedIds() {
    return props.selected;
  }

  get addOpen() {
    return props.addOpen;
  }

  set addOpen(value: boolean) {
    props.addOpen = value;
  }

  get addCode() {
    return props.addCode;
  }

  set addCode(value: string) {
    props.addCode = value;
  }

  get addErr() {
    return props.addErr;
  }

  set addErr(value: string) {
    props.addErr = value;
  }

  get empty(): EmptyState | null {
    if (props.loading || props.rows.length) return null;

    if (props.search.trim()) {
      return {
        title: `No props match "${props.search}"`,
        text: 'Check the spelling, or add the prop with its model name.',
        action: `Add ${props.search}`,
        run: () => this.addFromSearch(),
      };
    }

    if (!props.list.length) {
      return {
        title: 'No props yet',
        text: 'Add a prop with its model name, or list your props in config.lua under Props.',
        action: 'Add a prop',
        run: () => this.toggleAdd(),
      };
    }

    return {
      title: 'Nothing in this list',
      text: 'No prop fits this filter right now. Pick All to see every prop.',
      action: 'Show all',
      run: () => (props.filter = 'all'),
    };
  }

  isOn(id: string) {
    return !!props.sel[id];
  }

  toggle(id: string) {
    props.toggle(id);
  }

  selectVisible(on: boolean) {
    props.selectVisible(on);
  }

  selectMissing() {
    props.selectWhere((prop) => prop.status === 'missing');
  }

  selectOwned() {}

  clear() {
    props.clearSel();
  }

  start() {
    props.start();
  }

  add() {
    props.add();
  }
}

export const vehicleCatalog = new VehicleCatalog();
export const propCatalog = new PropCatalog();
export type AnyCatalog = VehicleCatalog | PropCatalog;
