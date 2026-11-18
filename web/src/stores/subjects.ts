import { fleet } from './fleet.svelte';
import { session } from './session.svelte';
import type { BodyPart, Category, Gender, ImageKind, MannequinForm, Piece, SubjectKind, WornBy } from './types';

export const GENDERS: [Gender, string][] = [
  ['male', 'Male'],
  ['female', 'Female'],
];
export const WORN_BY: [WornBy, string][] = [
  ['person', 'Person'],
  ['item', 'Item only'],
  ['mannequin', 'Mannequin'],
];
export const WORN_BY_HINTS: Record<WornBy, string> = {
  person: 'A person in the base outfit wears the piece.',
  item: 'Only the piece, with no body.',
  mannequin: 'A plain shop form in your colour wears the piece.',
};
export const FORM_NAMES: Record<string, string> = {
  auto: 'Auto',
  full: 'Full body',
  torso: 'Torso',
  torsoHead: 'Torso with head',
  legs: 'Legs',
  head: 'Head',
  arm: 'Arm',
  wholeArm: 'Whole arm',
  shins: 'Lower legs',
};
export const MANNEQUIN_NOTES = {
  ready: '',
  missing: 'Start evolent_studio_mannequin on the server to use it',
  old: 'Update evolent_studio_mannequin, this version has no shop forms',
};

export const formName = (id: string) => FORM_NAMES[id] || id;
export const formKey = (gender: Gender) => (gender === 'female' ? 'mannequinFormFemale' : 'mannequinFormMale');

export function bodyPartOf(isProp: boolean, slot: number): BodyPart | undefined {
  return (isProp ? session.mannequin.props : session.mannequin.components)[String(slot)];
}

export function formFor(picked: string, part: BodyPart | undefined): { form?: MannequinForm; isUsual: boolean } {
  const forms = session.mannequin.forms;
  const own = picked !== 'auto' ? forms.find((form) => form.id === picked) : undefined;

  if (own && part && own.carries.includes(part)) return { form: own, isUsual: false };

  const usual = part ? session.mannequin.usual[part] : undefined;
  return { form: forms.find((form) => form.id === (usual || 'full')), isUsual: true };
}
export const CATEGORIES: Category[] = [
  { slot: 11, isProp: false, label: 'Tops' },
  { slot: 8, isProp: false, label: 'Undershirts' },
  { slot: 3, isProp: false, label: 'Arms' },
  { slot: 4, isProp: false, label: 'Legs' },
  { slot: 6, isProp: false, label: 'Shoes' },
  { slot: 1, isProp: false, label: 'Masks' },
  { slot: 2, isProp: false, label: 'Hair' },
  { slot: 5, isProp: false, label: 'Bags' },
  { slot: 7, isProp: false, label: 'Accessories' },
  { slot: 9, isProp: false, label: 'Body armour' },
  { slot: 10, isProp: false, label: 'Decals' },
  { slot: 0, isProp: true, label: 'Hats' },
  { slot: 1, isProp: true, label: 'Glasses' },
  { slot: 2, isProp: true, label: 'Ears' },
  { slot: 6, isProp: true, label: 'Watches' },
  { slot: 7, isProp: true, label: 'Bracelets' },
];
export const IMAGE_LAYERS = ['Black backdrop', 'White backdrop', 'Without the piece', 'Form on black', 'Form on white'];
export const KIND_NAMES: Record<SubjectKind, string> = { vehicle: 'Car', prop: 'Prop', clothing: 'Clothes' };
export const KIND_WORDS: Record<SubjectKind, string> = { vehicle: 'car', prop: 'prop', clothing: 'piece' };
export const KIND_ICONS: Record<SubjectKind, string> = { vehicle: 'car', prop: 'box', clothing: 'shirt' };

export const keyOf = (kind: SubjectKind, name: string) => (kind === 'vehicle' ? name : `${kind}:${name}`);

export function parseKey(key: string): { kind: SubjectKind; name: string } {
  const at = key.indexOf(':');
  if (at < 0) return { kind: 'vehicle', name: key };

  return { kind: key.slice(0, at) as ImageKind, name: key.slice(at + 1) };
}

export const categoryOf = (isProp: boolean, slot: number) =>
  CATEGORIES.find((category) => category.isProp === isProp && category.slot === slot);

export function clothingName(piece: Piece) {
  const { gender, isProp, slot, drawable, texture } = piece;
  return isProp ? `${gender}_prop_${slot}_${drawable}_${texture}` : `${gender}_${slot}_${drawable}_${texture}`;
}

export function parseClothing(name: string): Piece | null {
  const found = /^(male|female)_(prop_)?(\d+)_(\d+)_(\d+)$/.exec(name);
  if (!found) return null;

  return { gender: found[1] as Gender, isProp: !!found[2], slot: +found[3], drawable: +found[4], texture: +found[5] };
}

export function clothingLabel(name: string) {
  const piece = parseClothing(name);
  if (!piece) return name;

  const category = categoryOf(piece.isProp, piece.slot)?.label || 'Piece';
  const gender = piece.gender === 'female' ? 'Female' : 'Male';
  return `${gender} ${category.toLowerCase()} ${piece.drawable}, texture ${piece.texture}`;
}

export function nameOf(key: string | undefined) {
  if (!key) return '';

  const { kind, name } = parseKey(key);
  if (kind === 'vehicle') return fleet.nameOf(name);
  if (kind === 'clothing') return clothingLabel(name);
  return name;
}

export function layerName(key: string | undefined, layer: number, steps: number) {
  if (!key || parseKey(key).kind === 'vehicle') return '';
  return steps === 1 ? 'Photo of the place' : IMAGE_LAYERS[layer - 1] || '';
}
