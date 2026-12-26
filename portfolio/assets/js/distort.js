// Distorsi hover: gambar pecah menjadi piksel di sekitar kursor. Satu konteks WebGL kecil dipakai bergantian,
// dipindahkan ke gambar yang sedang disentuh kursor.
const VS = 'attribute vec2 a; varying vec2 v; void main(){ v = a*.5+.5; gl_Position = vec4(a,0.,1.); }';
const FS = `precision mediump float; varying vec2 v; uniform sampler2D t; uniform vec2 m, vel, box, img, pos; uniform float s;
vec2 cover(vec2 u){ float k = max(box.x/img.x, box.y/img.y); vec2 z = box/(img*k); return u*z + (1.-z)*pos; }
void main(){
  vec2 as = vec2(box.x/box.y, 1.), g = floor(vec2(26.*as.x, 26.));
  vec2 c = (floor(v*g)+.5)/g; float d = distance(c*as, m*as), f = smoothstep(.42, 0., d)*s;
  vec2 dir = normalize((c-m)*as + 1e-4), u = mix(v, c + (v-c)*.25, f) - dir*f*.1 - vel*f*.55;
  u = clamp(u, 0., 1.); vec2 o = dir*f*.018;
  vec3 col = vec3(texture2D(t, cover(u+o)).r, texture2D(t, cover(u)).g, texture2D(t, cover(u-o)).b);
  gl_FragColor = vec4(col, 1.);
}`;

export function distort(ticker) {
  const cv = document.createElement('canvas'), gl = cv.getContext('webgl', { antialias: false, alpha: false, powerPreference: 'low-power' });
  if (!gl) return null;
  const sh = (type, src) => { const o = gl.createShader(type); gl.shaderSource(o, src); gl.compileShader(o); return o; };
  const pr = gl.createProgram(); gl.attachShader(pr, sh(gl.VERTEX_SHADER, VS)); gl.attachShader(pr, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(pr);
  if (!gl.getProgramParameter(pr, gl.LINK_STATUS)) return null;
  gl.useProgram(pr);
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
  gl.enableVertexAttribArray(0); gl.bindAttribLocation(pr, 0, 'a'); gl.vertexAttribPointer(gl.getAttribLocation(pr, 'a'), 2, gl.FLOAT, false, 0, 0);
  const U = Object.fromEntries(['m', 'vel', 'box', 'img', 'pos', 's'].map((n) => [n, gl.getUniformLocation(pr, n)]));
  gl.pixelStorei(gl.UNPACK_FLIP_Y_WEBGL, 1);
  const tex = new Map();
  let host = null, on = false, s = 0, m = [0.5, 0.5], g = [0.5, 0.5], vel = [0, 0], size = [1, 1];

  const texture = (img) => {
    if (tex.has(img)) return tex.get(img);
    const o = gl.createTexture(); gl.bindTexture(gl.TEXTURE_2D, o); gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, gl.RGB, gl.UNSIGNED_BYTE, img);
    for (const [k, v] of [[gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE], [gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR]]) gl.texParameteri(gl.TEXTURE_2D, k, v);
    tex.set(img, o); return o;
  };
  const draw = () => {
    const e = 0.14; for (const i of [0, 1]) { const d = (g[i] - m[i]) * e; m[i] += d; vel[i] += (d * 3 - vel[i]) * 0.2; }
    s += ((on ? 1 : 0) - s) * 0.1;
    gl.uniform2fv(U.m, m); gl.uniform2fv(U.vel, vel); gl.uniform2fv(U.box, size); gl.uniform1f(U.s, s); gl.drawArrays(gl.TRIANGLES, 0, 3);
    if (!on && s < 0.01) { ticker.remove(draw); cv.remove(); host = null; }
  };
  const at = (e, b) => [(e.clientX - b.left) / b.width, 1 - (e.clientY - b.top) / b.height];
  const enter = (e) => {
    const el = e.currentTarget, img = el.querySelector('img'); if (!img?.complete || !img.naturalWidth) return;
    const b = el.getBoundingClientRect(); on = true;
    if (host !== el) {
      host = el; s = 0; vel = [0, 0]; m = at(e, b); size = [b.width, b.height];
      const d = Math.min(devicePixelRatio || 1, 1.5); cv.width = b.width * d; cv.height = b.height * d; gl.viewport(0, 0, cv.width, cv.height);
      gl.bindTexture(gl.TEXTURE_2D, texture(img)); gl.uniform2f(U.img, img.naturalWidth, img.naturalHeight);
      const p = getComputedStyle(img).objectPosition.split(' ').map((x) => parseFloat(x) / 100); gl.uniform2f(U.pos, p[0], 1 - p[1]);
      ticker.remove(draw); draw(); img.after(cv); ticker.add(draw);
    }
    g = at(e, b);
  };
  const move = (e) => { if (host === e.currentTarget) g = at(e, host.getBoundingClientRect()); };
  const leave = () => { on = false; };
  document.querySelectorAll('[data-distort]').forEach((el) => { el.addEventListener('pointerenter', enter); el.addEventListener('pointermove', move, { passive: true }); el.addEventListener('pointerleave', leave); });
  return cv;
}
