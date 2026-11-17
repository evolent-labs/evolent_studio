import { useLook } from '../lib/photos';
import { studio } from './studio.svelte';
import { nameOf } from './subjects';
import type { Settings } from './types';

useLook((model) => ({ look: $state.snapshot(studio.settings) as Settings, name: nameOf(model) }));
