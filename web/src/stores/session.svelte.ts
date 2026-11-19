import type { OpenMessage } from './protocol';
import type { Block, Mannequin, Tab } from './types';

const NO_MANNEQUIN: Mannequin = { status: 'missing', forms: [], usual: {}, components: {}, props: {} };

class Session {
  open = $state(false);
  block = $state<Block>(null);
  ace = $state('');
  accent = $state('#C3FF00');
  limitKb = $state(64);
  mannequin = $state.raw<Mannequin>(NO_MANNEQUIN);
  expressions = $state.raw<string[]>([]);
  tab = $state<Tab>('vehicles');
  closed = $state(false);

  opened(message: OpenMessage) {
    this.open = true;
    this.block = message.block || null;
    this.ace = message.ace || '';
    this.accent = message.accent || '#C3FF00';
    this.limitKb = message.limitKb || 64;
    this.setMannequin(message.mannequin);
    this.expressions = Array.isArray(message.expressions) ? message.expressions : [];
    this.closed = false;
  }

  setMannequin(mannequin?: Partial<Mannequin>) {
    this.mannequin = mannequin?.status === 'ready' ? { ...NO_MANNEQUIN, ...mannequin } : { ...NO_MANNEQUIN, status: mannequin?.status || 'missing' };
  }

  setClosed(closed: boolean) {
    this.closed = closed;
  }
}

export const session = new Session();
