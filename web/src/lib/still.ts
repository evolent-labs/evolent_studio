import { gameTexture } from './glass';

const VERTEX = `attribute vec2 a_position; varying vec2 uv;
  void main() { gl_Position = vec4(a_position, 0.0, 1.0); uv = a_position * 0.5 + 0.5; }`;
const FRAGMENT = `precision mediump float; varying vec2 uv; uniform sampler2D external_texture;
  void main() { gl_FragColor = vec4(texture2D(external_texture, uv).rgb, 1.0); }`;
const COPY_MS = 120;
const LONGEST_MS = 60000;

let still: HTMLCanvasElement | null = null;
let timer = 0;

function drop() {
  clearTimeout(timer);
  still?.getContext('webgl')?.getExtension('WEBGL_lose_context')?.loseContext();
  still?.remove();
  still = null;
}

function hold() {
  if (still) return;

  const canvas = document.createElement('canvas');
  const gl = canvas.getContext('webgl', { antialias: false, depth: false, stencil: false, alpha: false, preserveDrawingBuffer: true });
  if (!gl) return;

  canvas.width = innerWidth;
  canvas.height = innerHeight;
  canvas.style.cssText = 'position:fixed;inset:0;width:100vw;height:100vh;z-index:-1;pointer-events:none';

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
  gameTexture(gl);
  gl.uniform1i(gl.getUniformLocation(program, 'external_texture'), 0);
  gl.viewport(0, 0, canvas.width, canvas.height);

  const started = performance.now();
  const copy = () => {
    if (still !== canvas) return;
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
    if (performance.now() - started < COPY_MS) requestAnimationFrame(copy);
  };

  still = canvas;
  document.body.prepend(canvas);
  requestAnimationFrame(copy);
  timer = window.setTimeout(drop, LONGEST_MS);
}

export function listenForStill() {
  addEventListener('message', (event) => {
    const data = event.data;
    if (!data || typeof data !== 'object' || typeof data.still !== 'boolean') return;

    if (data.still) hold();
    else drop();
  });
}
