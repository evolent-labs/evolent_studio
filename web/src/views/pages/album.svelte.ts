import { toClipboard } from '../../lib/clipboard';
import {
  clothes,
  clothingLabel,
  fleet,
  gallery,
  keyOf,
  parseKey,
  props,
  session,
  uploads,
  type ImageKind,
  type SubjectKind,
} from '../../stores';

export type GalleryItem = {
  key: string;
  kind: SubjectKind;
  id: string;
  name: string;
  updatedAt?: number;
  sizeKb?: number;
  url?: string;
};

export const KINDS: [SubjectKind, string][] = [
  ['vehicle', 'Vehicles'],
  ['prop', 'Props'],
  ['clothing', 'Clothes'],
];

const LISTS: Record<SubjectKind, { tab: 'vehicles' | 'props' | 'clothes'; many: string; open: string; icon: string; hint: string }> = {
  vehicle: {
    tab: 'vehicles',
    many: 'photos',
    open: 'Open vehicle list',
    icon: 'grid',
    hint: 'Pick vehicles in the list and press Photograph. Each car shows up here in any colour you pick above.',
  },
  prop: {
    tab: 'props',
    many: 'props',
    open: 'Open the prop list',
    icon: 'box',
    hint: 'Pick them in the Props list and press Photograph. Each one shows up here as one cut out picture.',
  },
  clothing: {
    tab: 'clothes',
    many: 'clothes',
    open: 'Open the clothes list',
    icon: 'shirt',
    hint: 'Pick them in the Clothes list and press Photograph. Each one shows up here as one cut out picture.',
  },
};

const storeOf = (kind: ImageKind) => (kind === 'prop' ? props : clothes);
const pictureName = (kind: ImageKind, id: string) => (kind === 'clothing' ? clothingLabel(id) : id);

function itemsOf(kind: SubjectKind): GalleryItem[] {
  if (kind === 'vehicle') {
    return fleet.photos.map((vehicle) => ({
      key: vehicle.id,
      kind,
      id: vehicle.id,
      name: vehicle.name,
      updatedAt: vehicle.updatedAt,
      sizeKb: vehicle.sizeKb,
      url: vehicle.url,
    }));
  }

  return storeOf(kind).photos.map((row) => ({
    key: keyOf(kind, row.id),
    kind,
    id: row.id,
    name: pictureName(kind, row.id),
    updatedAt: row.updatedAt,
    sizeKb: row.sizeKb,
    url: row.url,
  }));
}

class GalleryView {
  size = $state('');
  copied = $state(false);
  busy = $state(false);

  totals = $derived<Record<SubjectKind, number>>({
    vehicle: fleet.photos.length,
    prop: props.photos.length,
    clothing: clothes.photos.length,
  });
  all = $derived(itemsOf(gallery.kind));
  items = $derived.by(() => {
    const term = gallery.search.trim().toLowerCase();
    if (!term) return this.all;

    return this.all.filter((item) => item.name.toLowerCase().indexOf(term) > -1 || item.id.indexOf(term) > -1);
  });
  item = $derived.by(() => {
    if (!gallery.detail) return undefined;

    const { kind } = parseKey(gallery.detail);
    return itemsOf(kind).find((entry) => entry.key === gallery.detail);
  });

  get total() {
    return this.all.length;
  }

  get words() {
    return LISTS[gallery.kind];
  }

  get empty() {
    if (this.items.length) return null;

    if (!this.total) {
      const words = this.words;

      return {
        icon: words.icon,
        title: gallery.kind === 'vehicle' ? 'No photos yet' : `No ${words.many} photographed yet`,
        text: words.hint,
        action: words.open,
        run: () => (session.tab = words.tab),
      };
    }

    return {
      icon: '',
      title: `No photo matches "${gallery.search}"`,
      text:
        gallery.kind === 'vehicle'
          ? 'Check the spelling, or search by spawn code.'
          : 'Check the spelling, or search by model or clothing name.',
      action: '',
      run: () => {},
    };
  }

  get linking() {
    return uploads.config.service !== 'off';
  }

  get canSave() {
    return uploads.config.hasToken;
  }

  get removeNote() {
    return this.item?.kind === 'vehicle'
      ? 'Owners see the default image until you photograph this model again.'
      : 'Other scripts get no picture of it until you photograph it again.';
  }

  pickKind(kind: SubjectKind) {
    gallery.kind = kind;
    gallery.search = '';
  }

  open(key: string) {
    gallery.detail = key;
    gallery.confirm = false;
    this.size = '';
  }

  close() {
    gallery.detail = null;
    gallery.confirm = false;
  }

  measured = (width: number, height: number) => {
    this.size = `${width} × ${height}`;
  };

  copyLink(url: string) {
    toClipboard(url);
    this.copied = true;
    setTimeout(() => (this.copied = false), 1500);
  }

  async saveLink(item: GalleryItem) {
    this.busy = true;
    if (item.kind === 'vehicle') await uploads.one(item.id);
    else await uploads.image(item.kind, item.id);
    this.busy = false;
  }

  saveLabel(item: GalleryItem) {
    if (this.busy) return 'Saving';
    return item.url ? 'Save again' : 'Save a link';
  }

  retake(item: GalleryItem) {
    gallery.retake(item.key);
  }

  remove(item: GalleryItem) {
    gallery.remove(item.key);
  }
}

export const galleryView = new GalleryView();
