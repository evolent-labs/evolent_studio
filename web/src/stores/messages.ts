import { clothes } from './clothes.svelte';
import { queueOf } from './defaults';
import { fleet } from './fleet.svelte';
import { gallery } from './gallery.svelte';
import { library } from './library.svelte';
import { props } from './props.svelte';
import type { ImageRowMessage, MessageOf, NuiMessage, RowMessage } from './protocol';
import { queue } from './queue.svelte';
import { session } from './session.svelte';
import { shot } from './shot.svelte';
import { studio } from './studio.svelte';
import { keyOf } from './subjects';
import { preview } from '../lib/look';
import type { Picture } from './types';
import { uploads } from './uploads.svelte';

function row(message: RowMessage) {
  const vehicle = fleet.byId.get(message.id);
  if (vehicle && message.status === 'failed' && vehicle.status === 'ready' && vehicle.updatedAt) {
    vehicle.error = message.error || undefined;
  } else if (vehicle) {
    vehicle.status = message.status;
    vehicle.error = message.error || undefined;
    vehicle.url = undefined;
    if (message.status === 'ready') {
      vehicle.updatedAt = message.updatedAt;
      vehicle.sizeKb = message.sizeKb;
      if (uploads.config.auto && uploads.ready) uploads.one(message.id);
    } else {
      vehicle.updatedAt = vehicle.sizeKb = undefined;
    }
  }
  if (message.status === 'missing' && gallery.detail === message.id) gallery.detail = null;
}

function imageRow(message: ImageRowMessage) {
  const store = message.kind === 'prop' ? props : clothes;
  const known = store.byId.get(message.name);
  const row: Picture = known || { id: message.name, name: message.name, status: 'missing' };

  if (message.status === 'failed' && row.status === 'ready' && row.updatedAt) {
    row.error = message.error || undefined;
  } else {
    row.status = message.status;
    row.error = message.error || undefined;
    row.url = undefined;
    row.updatedAt = message.status === 'ready' ? message.updatedAt : undefined;
    row.sizeKb = message.status === 'ready' ? message.sizeKb : undefined;
  }

  const key = keyOf(message.kind, message.name);
  const dropped = message.status === 'missing' && message.kind === 'clothing';

  if (dropped) store.list = store.list.filter((entry) => entry.id !== message.name);
  else if (!known) store.list.push(row);

  if (message.status === 'ready' && uploads.config.auto && uploads.ready) uploads.image(message.kind, message.name);
  if (message.status === 'missing' && gallery.detail === key) gallery.detail = null;
}

const HANDLERS: { [Type in NuiMessage['type']]: (message: MessageOf<Type>) => void } = {
  open(message) {
    session.opened(message);
    fleet.loading = true;
    props.loading = true;
    clothes.loading = true;
    clothes.counted = false;
    studio.opened(message);
    library.opened(message);
    uploads.use(message.upload);
    uploads.error = '';
    queue.state = queueOf(message.queue);
    shot.clear();
    gallery.sendColours();
  },
  close() {
    shot.shooting = null;
    session.open = false;
  },
  shooting(message) {
    shot.shooting = message.on
      ? { layer: message.layer || 1, steps: message.steps || 3, model: message.model || '', kind: message.kind }
      : null;
  },
  vehicles(message) {
    fleet.list = message.list || [];
    fleet.loading = false;
  },
  row,
  upload(message) {
    uploads.use(message.upload);
  },
  queue(message) {
    queue.state = queueOf(message.queue);
  },
  spot(message) {
    studio.face = Math.round(message.h || 0);
  },
  styles(message) {
    library.gotStyles(message);
  },
  model(message) {
    studio.isAircraft = !!message.isAircraft;
    studio.model = message.model || '';
    studio.kind = 'vehicle';
    studio.name = studio.model;
    studio.carError = '';
    shot.test = null;
    preview.seen = null;
    preview.since = performance.now();
  },
  subject(message) {
    studio.kind = message.kind || 'prop';
    studio.name = message.name || '';
    studio.carError = '';
    shot.test = null;
    preview.seen = null;
    preview.since = performance.now();
  },
  images(message) {
    props.list = message.props || [];
    props.loading = false;
    clothes.list = message.clothes || [];
    clothes.loading = false;
  },
  image: imageRow,
  camera(message) {
    const { rot, height, fov, distance } = message;
    if ([rot, height, fov, distance].every((value) => typeof value === 'number')) studio.useCamera({ rot, height, fov, distance });
  },
  cameras(message) {
    studio.cameras = message.cameras && typeof message.cameras === 'object' ? message.cameras : {};
  },
  mannequin(message) {
    session.setMannequin(message);
  },
  nocar(message) {
    studio.carError = `${message.model}: ${message.error || 'could not be shown'}`;
  },
  places(message) {
    library.gotPlaces(message);
  },
};

const KNOWN = new Set(Object.keys(HANDLERS));

export function isNuiMessage(data: unknown): data is NuiMessage {
  if (!data || typeof data !== 'object') return false;
  const type = (data as { type?: unknown }).type;
  return typeof type === 'string' && KNOWN.has(type);
}

export function receive(message: NuiMessage) {
  const handle = HANDLERS[message.type] as (message: NuiMessage) => void;
  handle(message);
}
