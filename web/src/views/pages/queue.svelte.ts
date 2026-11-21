import { clothes, fleet, layerName, nameOf, parseKey, props, queue, LAYERS, type SubjectKind } from '../../stores';

export type QueueItem = { key: string; kind: SubjectKind; name: string; code: string; ready: boolean; version?: number };

function itemOf(key: string): QueueItem {
  const { kind, name } = parseKey(key);
  const stored = kind === 'vehicle' ? fleet.byId.get(name) : (kind === 'prop' ? props : clothes).byId.get(name);

  return { key, kind, name: nameOf(key), code: name, ready: stored?.status === 'ready', version: stored?.updatedAt };
}

class QueueView {
  run = $derived(queue.state);
  percent = $derived(this.run ? Math.round(((this.run.done || 0) / (this.run.total || 1)) * 100) : 0);
  waiting = $derived(!!this.run && !this.run.current && this.run.list.length > 0);
  current = $derived(this.run?.current ? itemOf(this.run.current) : this.waiting && this.run ? itemOf(this.run.list[0]) : null);
  next = $derived(this.run ? (this.waiting ? this.run.list.slice(1) : this.run.list).map(itemOf) : []);
  failed = $derived(this.run ? this.run.failed.map((failure) => ({ ...itemOf(failure.id), error: failure.error })) : []);

  get paused() {
    return this.run?.status === 'paused';
  }

  get done() {
    return this.run?.status === 'done';
  }

  get label() {
    if (this.paused) return this.waiting ? 'Paused, next up' : 'Paused';
    return 'Photographing now';
  }

  get layer() {
    return this.run?.layer || 1;
  }

  get steps() {
    return this.run?.steps || 3;
  }

  get layerLabel() {
    return layerName(this.run?.current, this.layer, this.steps) || LAYERS[this.layer - 1];
  }

  get left() {
    return this.run ? this.run.list.length : 0;
  }

  toggle() {
    queue.act(this.paused ? 'resume' : 'pause');
  }
}

export const queueView = new QueueView();
