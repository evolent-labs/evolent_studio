import { toClipboard } from '../../lib/clipboard';
import { uploads, type Upload } from '../../stores';

export const PLACES: { id: Upload['service']; label: string; note: string; icon: string }[] = [
  { id: 'off', label: 'Nowhere', note: 'Photos stay in the game only.', icon: 'close' },
  { id: 'fivemanage', label: 'Fivemanage', note: 'Image hosting made for FiveM.', icon: 'upload' },
  { id: 'discord', label: 'Discord', note: 'Posted into a channel by a webhook.', icon: 'link' },
  { id: 'folder', label: 'Server folder', note: 'Files in the photos folder of this resource.', icon: 'folder' },
];

const KEYS: Record<string, { label: string; line: string; help: string }> = {
  fivemanage: {
    label: 'API token',
    line: 'set evolent_studio:fivemanage "your-token"',
    help: 'On fivemanage.com open your dashboard and make a token for images.',
  },
  discord: {
    label: 'Webhook link',
    line: 'set evolent_studio:discord "https://discord.com/api/webhooks/..."',
    help: 'In Discord open the channel settings, Integrations, Webhooks, make one and copy its link.',
  },
};

export const NOTES = {
  intro:
    'Save each photo somewhere and get a link that other scripts, a website or Discord can show. The garage app does not need this, it paints the photos itself.',
  discord:
    "Every photo is posted into the channel of the webhook. Discord's own links stop working outside Discord after about a day, so for a website pick another place.",
  folder:
    'Pictures go into the photos folder of this resource on the server, one file per model. No key is needed. Other pages can show a new file after the resource is restarted.',
  keyEnd: 'Add it to server.cfg, then restart this resource.',
  format: 'WebP is several times smaller. Pick PNG when another script only reads .png files.',
  colours: 'A link shows one picture, so it has one paint. Pick the one your site or Discord should show.',
  exports:
    'Vehicles, props and clothes are counted together. Other scripts get a link with exports.evolent_studio:GetUrl(model) on the server, or GetImageUrl(kind, name) for a prop or a piece of clothing.',
};

class SettingsView {
  copied = $state(false);
  copiedLine = $state(false);

  get config() {
    return uploads.config;
  }

  get on() {
    return uploads.config.service !== 'off';
  }

  get ready() {
    return this.on && uploads.config.hasToken;
  }

  get key() {
    return KEYS[uploads.config.service];
  }

  get photos() {
    return uploads.photos;
  }

  get linked() {
    return uploads.photos.filter((photo) => photo.url).length;
  }

  get unlinked() {
    return this.photos.length - this.linked;
  }

  get share() {
    const progress = uploads.progress;
    return progress ? (progress.done / Math.max(1, progress.total)) * 100 : 0;
  }

  get canSaveMissing() {
    return this.ready && !uploads.progress && this.unlinked > 0;
  }

  get canSaveAll() {
    return this.ready && !uploads.progress && this.photos.length > 0;
  }

  copyLine() {
    toClipboard(this.key.line);
    this.copiedLine = true;
    setTimeout(() => (this.copiedLine = false), 1500);
  }

  copyAll() {
    const links: Record<string, string> = {};
    for (const photo of this.photos) if (photo.url) links[photo.key] = photo.url;

    toClipboard(JSON.stringify(links, null, 2));
    this.copied = true;
    setTimeout(() => (this.copied = false), 1500);
  }
}

export const settingsView = new SettingsView();
