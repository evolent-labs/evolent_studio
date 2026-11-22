import type {
  Mannequin,
  PersonChoices,
  Block,
  CameraPreset,
  Garage,
  ImageKind,
  Picture,
  Queue,
  SavedPlace,
  Settings,
  Style,
  Upload,
  Vehicle,
} from './types';

export type OpenMessage = {
  type: 'open';
  block?: Block;
  ace?: string;
  accent?: string;
  limitKb?: number;
  studio?: Partial<Settings>;
  defaults?: Partial<Settings>;
  garages?: Garage[];
  images?: string[];
  styles?: Style[];
  places?: SavedPlace[];
  cameras?: Record<string, CameraPreset>;
  mannequin?: Partial<Mannequin>;
  expressions?: string[];
  person?: Partial<PersonChoices>;
  upload?: Upload;
  queue?: Queue | null;
};
export type RowMessage = {
  type: 'row';
  id: string;
  status: Vehicle['status'];
  error?: string;
  updatedAt?: number;
  sizeKb?: number;
};
export type ImageRowMessage = {
  type: 'image';
  kind: ImageKind;
  name: string;
  status: Picture['status'];
  error?: string;
  updatedAt?: number;
  sizeKb?: number;
};
export type StylesMessage = { type: 'styles'; styles?: Style[]; added?: string };
export type PlacesMessage = { type: 'places'; places?: SavedPlace[]; added?: string };

export type NuiMessage =
  | OpenMessage
  | { type: 'close' }
  | { type: 'shooting'; on?: boolean; layer?: number; steps?: number; model?: string; kind?: ImageKind }
  | { type: 'vehicles'; list?: Vehicle[] }
  | RowMessage
  | { type: 'upload'; upload?: Upload }
  | { type: 'queue'; queue?: Queue | null }
  | { type: 'spot'; h?: number }
  | StylesMessage
  | { type: 'model'; model?: string; isAircraft?: boolean }
  | { type: 'nocar'; model?: string; error?: string }
  | { type: 'subject'; kind?: ImageKind; name?: string }
  | { type: 'images'; props?: Picture[]; clothes?: Picture[] }
  | ({ type: 'camera' } & Partial<CameraPreset>)
  | { type: 'cameras'; cameras?: Record<string, CameraPreset> }
  | ({ type: 'mannequin' } & Partial<Mannequin>)
  | ImageRowMessage
  | PlacesMessage;

export type MessageOf<Type extends NuiMessage['type']> = Extract<NuiMessage, { type: Type }>;
