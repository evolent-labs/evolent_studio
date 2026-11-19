import type { Status } from '../../stores';

export const STATUS: Record<Status, string> = {
  ready: 'Ready',
  missing: 'Missing',
  failed: 'Failed',
  queued: 'Queued',
  shooting: 'Shooting',
};

const MONTHS = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

export const daysSince = (at: number) => Math.floor((Date.now() / 1000 - at) / 86400);

export function ago(at?: number) {
  if (!at) return '';

  const days = daysSince(at);
  if (days < 1) return 'Today';
  if (days === 1) return 'Yesterday';
  if (days < 7) return `${days} days ago`;
  if (days < 14) return '1 week ago';
  if (days < 31) return `${Math.floor(days / 7)} weeks ago`;
  if (days < 62) return '1 month ago';
  return `${Math.floor(days / 30)} months ago`;
}

export function date(at?: number) {
  if (!at) return '';

  const taken = new Date(at * 1000);
  return `${taken.getDate()} ${MONTHS[taken.getMonth()]} ${taken.getFullYear()}`;
}

export const owners = (own: number) => (own === 0 ? 'No owners' : own === 1 ? '1 owner' : `${own} owners`);
export const count = (total: number, one: string, many = `${one}s`) => `${total} ${total === 1 ? one : many}`;
