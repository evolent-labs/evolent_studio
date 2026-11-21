const PLAIN_VIEW = 1205367680;

export type GameView = { texture: WebGLTexture; upsideDown: boolean };

function placeholder(gl: WebGLRenderingContext) {
  const texture = gl.createTexture()!;
  gl.bindTexture(gl.TEXTURE_2D, texture);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, 1, 1, 0, gl.RGBA, gl.UNSIGNED_BYTE, new Uint8Array([0, 0, 255, 255]));
  return texture;
}

export function gameTexture(gl: WebGLRenderingContext) {
  const texture = placeholder(gl);
  gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.NEAREST);
  gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.NEAREST);
  gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
  gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
  gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.MIRRORED_REPEAT);
  gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.REPEAT);
  gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
  return texture;
}

export function plainGameTexture(gl: WebGLRenderingContext): WebGLTexture | null {
  while (gl.getError() !== gl.NO_ERROR);
  const texture = placeholder(gl);
  gl.texParameterf(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, PLAIN_VIEW);
  const isTaken = gl.getError() === gl.NO_ERROR;
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MAG_FILTER, gl.LINEAR);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE);
  gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
  if (isTaken) return texture;

  gl.deleteTexture(texture);
  return null;
}

export function gameView(gl: WebGLRenderingContext): GameView {
  const plain = plainGameTexture(gl);
  if (plain) return { texture: plain, upsideDown: true };

  return { texture: gameTexture(gl), upsideDown: false };
}

export function legacyView(gl: WebGLRenderingContext): GameView {
  return { texture: gameTexture(gl), upsideDown: false };
}

export function isPlaceholder(rgba: Uint8Array) {
  for (let i = 0; i < rgba.length; i += 4) {
    const isBlue = rgba[i] <= 8 && rgba[i + 1] <= 8 && rgba[i + 2] >= 247;
    const isBlack = rgba[i] <= 2 && rgba[i + 1] <= 2 && rgba[i + 2] <= 2;
    if (!isBlue && !isBlack) return false;
  }
  return true;
}
