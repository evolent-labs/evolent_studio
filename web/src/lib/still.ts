import { gameTexture } from './glass';

const VERTEX = `attribute vec2 a_position; varying vec2 uv;
  void main() { gl_Position = vec4(a_position, 0.0, 1.0); uv = a_position * 0.5 + 0.5; }`;
const FRAGMENT = `precision mediump float; varying vec2 uv; uniform sampler2D external_texture;
  void main() { gl_FragColor = vec4(texture2D(external_texture, uv).rgb, 1.0); }`;
const COPY_MS = 120;
const LONGEST_MS = 60000;

type Still = { canvas: HTMLCanvasElement; gl: WebGLRenderingContext; texture: WebGLTexture | null };

let still: Still | null = null;
let holding = false;
let timer = 0;

function make(): Still | null {
  const canvas = document.createElement('canvas');
  const gl = canvas.getContext('webgl', { antialias: false, depth: false, stencil: false, alpha: false, preserveDrawingBuffer: true });
  if (!gl) return null;

  canvas.style.cssText = 'position:fixed;inset:0;width:100vw;height:100vh;z-index:-1;pointer-events:none;display:none';

  const shader = (type: number, source: string) => {
    const compiled = gl.createShader(type)!;
    gl.shaderSource(compiled, source);
    gl.compileShader(compiled);
    return compiled;
  };
  const program = gl.createProgram()!;
  gl.attachShader(program, shader(gl.VERTEX_SHADER, VERTEX));
  gl.attachShader(program, shader(gl.FRAGMENT_SHADER, FRAGMENT));
  gl.linkProgram(program);
  gl.useProgram(program);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
  gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
  const at = gl.getAttribLocation(program, 'a_position');
  gl.vertexAttribPointer(at, 2, gl.FLOAT, false, 0, 0);
  gl.enableVertexAttribArray(at);
  gl.activeTexture(gl.TEXTURE0);
  const texture = gameTexture(gl);
  gl.uniform1i(gl.getUniformLocation(program, 'external_texture'), 0);

  document.body.prepend(canvas);
  return { canvas, gl, texture };
}

function drop() {
  clearTimeout(timer);
  holding = false;
  if (still) still.canvas.style.display = 'none';
}

function hold() {
  if (holding) return;

  still = still || make();
  if (!still) return;

  const { canvas, gl, texture } = still;
  gl.bindTexture(gl.TEXTURE_2D, texture);
  if (canvas.width !== innerWidth || canvas.height !== innerHeight) {
    canvas.width = innerWidth;
    canvas.height = innerHeight;
  }
  gl.viewport(0, 0, canvas.width, canvas.height);
  canvas.style.display = 'block';
  holding = true;

  const started = performance.now();
  const copy = () => {
    if (!holding) return;
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
    if (performance.now() - started < COPY_MS) requestAnimationFrame(copy);
  };

  requestAnimationFrame(copy);
  timer = window.setTimeout(drop, LONGEST_MS);
}

const nextFrame = () => new Promise<void>((done) => requestAnimationFrame(() => requestAnimationFrame(() => done())));

export async function grabGame() {
  still = still || make();
  if (!still) throw new Error('The game picture is not available');

  await nextFrame();

  const { gl, texture } = still;
  const w = innerWidth;
  const h = innerHeight;
  const target = gl.createTexture();
  gl.bindTexture(gl.TEXTURE_2D, target);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, w, h, 0, gl.RGBA, gl.UNSIGNED_BYTE, null);
  const fbo = gl.createFramebuffer();
  gl.bindFramebuffer(gl.FRAMEBUFFER, fbo);
  gl.framebufferTexture2D(gl.FRAMEBUFFER, gl.COLOR_ATTACHMENT0, gl.TEXTURE_2D, target, 0);
  gl.bindTexture(gl.TEXTURE_2D, texture);
  gl.viewport(0, 0, w, h);
  gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);

  const raw = new Uint8Array(w * h * 4);
  gl.readPixels(0, 0, w, h, gl.RGBA, gl.UNSIGNED_BYTE, raw);
  gl.bindFramebuffer(gl.FRAMEBUFFER, null);
  gl.deleteFramebuffer(fbo);
  gl.deleteTexture(target);
  gl.viewport(0, 0, still.canvas.width, still.canvas.height);

  const out = document.createElement('canvas');
  out.width = w;
  out.height = h;
  const context = out.getContext('2d')!;
  const image = context.createImageData(w, h);
  const row = w * 4;
  for (let y = 0; y < h; y++) image.data.set(raw.subarray((h - 1 - y) * row, (h - y) * row), y * row);
  context.putImageData(image, 0, 0);

  return out.toDataURL('image/png');
}

export function listenForStill() {
  if (!still) still = make();

  addEventListener('message', (event) => {
    const data = event.data;
    if (!data || typeof data !== 'object' || typeof data.still !== 'boolean') return;

    if (data.still) hold();
    else drop();
  });
}
