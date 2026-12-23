// A cube in WebGL. It knows nothing about cubing: it shows 54 colours and
// turns layers, as told by `film` in web.mbt.

const vertex = `#version 300 es
in vec3 at; in vec3 normal;
uniform mat4 lens; uniform mat3 look; uniform mat3 turn; uniform vec3 place; uniform float far;
out vec3 inside; out vec3 facing; out vec3 eye;
void main() {
  vec3 p = look * (turn * (at + place));
  inside = at; facing = look * (turn * normal); eye = vec3(0., 0., far) - p;
  gl_Position = lens * vec4(p.xy, p.z - far, 1.);
}`

const fragment = `#version 300 es
precision highp float;
in vec3 inside; in vec3 facing; in vec3 eye;
uniform vec4 paint[6]; uniform mat3 look; uniform mat3 turn;
out vec4 color;
void main() {
  // which side of the little cube this is, and where on that side
  vec3 a = abs(inside); int side; vec2 q; vec3 u, v;
  if (a.x >= a.y && a.x >= a.z) { side = inside.x > 0. ? 0 : 1; q = inside.yz; u = vec3(0,1,0); v = vec3(0,0,1); }
  else if (a.y >= a.z) { side = inside.y > 0. ? 2 : 3; q = inside.xz; u = vec3(1,0,0); v = vec3(0,0,1); }
  else { side = inside.z > 0. ? 4 : 5; q = inside.xy; u = vec3(1,0,0); v = vec3(0,1,0); }
  // distance to the border of the sticker, negative inside
  vec2 d = abs(q) - vec2(.31);
  float border = length(max(d, 0.)) + min(max(d.x, d.y), 0.) - .115;
  float soft = max(fwidth(border), .001);
  float sticker = paint[side].a * (1. - smoothstep(-soft, soft, border));
  vec3 n = normalize(facing);
  // the edge of a sticker is a little round
  vec2 out2 = length(max(d, 0.)) > .0001 ? normalize(max(d, 0.)) * sign(q) : (d.x > d.y ? vec2(sign(q.x), 0.) : vec2(0., sign(q.y)));
  float slope = smoothstep(-.05, 0., border) * sticker * .55;
  n = normalize(n + look * (turn * (u * out2.x + v * out2.y)) * slope);
  vec3 base = mix(vec3(.012, .013, .017), pow(paint[side].rgb, vec3(2.2)), sticker);
  vec3 e = normalize(eye), key = normalize(vec3(-.55, .55, .95)), fill = normalize(vec3(.9, .15, .55));
  float light = .43 + .08 * n.y + .62 * max(dot(n, key), 0.) + .34 * max(dot(n, fill), 0.);
  float shine = pow(max(dot(n, normalize(key + e)), 0.), 70.) * .42 + pow(max(dot(n, normalize(fill + e)), 0.), 40.) * .1;
  float rim = pow(1. - max(dot(n, e), 0.), 4.) * .12;
  color = vec4(pow(base * light + shine + rim, vec3(1. / 2.2)), 1.);
}`

/// 3x3 matrices, column by column, as WebGL wants them.
const times = (a, b) => { const o = []; for (let c = 0; c < 3; c++) for (let r = 0; r < 3; r++) o.push(a[r] * b[c * 3] + a[3 + r] * b[c * 3 + 1] + a[6 + r] * b[c * 3 + 2]); return o }
const round = (axis, angle) => { const c = Math.cos(angle), s = Math.sin(angle); return axis === 0 ? [1,0,0, 0,c,s, 0,-s,c] : axis === 1 ? [c,0,-s, 0,1,0, s,0,c] : [c,s,0, -s,c,0, 0,0,1] }
const apply = (m, p) => [0, 1, 2].map(r => m[r] * p[0] + m[3 + r] * p[1] + m[6 + r] * p[2])
const still = [1,0,0, 0,1,0, 0,0,1]

/// One little cube with round edges: position and normal of each corner.
function littleCube() {
  const half = .492, edge = .07, flat = half - edge, line = []
  for (let k = 4; k >= 0; k--) line.push(-flat - edge * Math.tan(k * Math.PI / 16))
  for (let k = 0; k <= 4; k++) line.push(flat + edge * Math.tan(k * Math.PI / 16))
  const points = [], corner = (axis, side, i, j) => {
    const p = [0, 0, 0]; p[axis] = side * half; p[(axis + 1) % 3] = line[i]; p[(axis + 2) % 3] = line[j]
    const inner = p.map(x => Math.max(-flat, Math.min(flat, x))), n = p.map((x, k) => x - inner[k]), l = Math.hypot(...n)
    points.push(...inner.map((x, k) => x + n[k] / l * edge), ...n.map(x => x / l))
  }
  for (let axis = 0; axis < 3; axis++) for (const side of [1, -1]) for (let i = 0; i < 9; i++) for (let j = 0; j < 9; j++)
    for (const [a, b] of side > 0 ? [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]] : [[0,0],[1,1],[1,0],[0,0],[0,1],[1,1]]) corner(axis, side, i + a, j + b)
  return new Float32Array(points)
}

/// `places` are the positions of the 54 stickers and `handle` is the element
/// that is dragged to turn the cube over. Returns nothing if the browser has no
/// WebGL.
export function cube3d(canvas, over, handle, places, paints) {
  const gl = canvas.getContext('webgl2', { antialias: true, alpha: true })
  if (!gl) return null
  const program = gl.createProgram()
  for (const [kind, text] of [[gl.VERTEX_SHADER, vertex], [gl.FRAGMENT_SHADER, fragment]]) {
    const s = gl.createShader(kind); gl.shaderSource(s, text); gl.compileShader(s)
    if (!gl.getShaderParameter(s, gl.COMPILE_STATUS)) { console.error(gl.getShaderInfoLog(s)); return null }
    gl.attachShader(program, s)
  }
  gl.linkProgram(program); gl.useProgram(program)
  const mesh = littleCube(), size = mesh.length / 6
  gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, mesh, gl.STATIC_DRAW)
  for (const [name, offset] of [['at', 0], ['normal', 12]]) { const l = gl.getAttribLocation(program, name); gl.enableVertexAttribArray(l); gl.vertexAttribPointer(l, 3, gl.FLOAT, false, 24, offset) }
  const at = Object.fromEntries(['lens', 'look', 'turn', 'place', 'far', 'paint'].map(n => [n, gl.getUniformLocation(program, n)]))
  gl.enable(gl.DEPTH_TEST); gl.enable(gl.CULL_FACE)

  const far = 12, reach = 2.72, home = { yaw: -.66, pitch: .47 }
  const rgb = Object.fromEntries(Object.entries(paints).map(([k, v]) => [k, [1, 3, 5].map(i => parseInt(v.slice(i, i + 2), 16) / 255)]))
  // the little cubes and which sticker each of their sides carries
  const little = new Map()
  places.forEach((p, i) => {
    const axis = p.findIndex(x => Math.abs(x) === 2), spot = p.map(x => Math.sign(x) * Math.min(1, Math.abs(x))), key = spot.join()
    if (!little.has(key)) little.set(key, { spot, stickers: [] })
    little.get(key).stickers.push([axis * 2 + (p[axis] > 0 ? 0 : 1), i])
  })
  let state = '', moving = null, view = { ...home }, arrows = [], frame = 0, onView = () => {}
  const pen = over.getContext('2d')
  const look = () => times(round(0, view.pitch), round(1, view.yaw))

  function draw() {
    frame = 0
    const scale = Math.min(window.devicePixelRatio || 1, 2), w = Math.round(canvas.clientWidth * scale), h = Math.round(canvas.clientHeight * scale)
    if (!w || !h) return
    if (canvas.width !== w || canvas.height !== h) { canvas.width = over.width = w; canvas.height = over.height = h }
    const m = look(), k = far / reach, near = 6, end = 18
    gl.viewport(0, 0, w, h); gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT | gl.DEPTH_BUFFER_BIT)
    gl.uniformMatrix4fv(at.lens, false, [k * Math.min(1, h / w), 0, 0, 0, 0, k * Math.min(1, w / h), 0, 0, 0, 0, -(end + near) / (end - near), -1, 0, 0, -2 * end * near / (end - near), 0])
    gl.uniformMatrix3fv(at.look, false, m); gl.uniform1f(at.far, far)
    const swing = moving && round(moving.axis, moving.angle)
    for (const { spot, stickers } of little.values()) {
      const paint = new Float32Array(24)
      for (const [side, i] of stickers) paint.set([...rgb[state[i]], 1], side * 4)
      gl.uniformMatrix3fv(at.turn, false, moving && moving.layers.includes(spot[moving.axis]) ? swing : still)
      gl.uniform3fv(at.place, spot); gl.uniform4fv(at.paint, paint); gl.drawArrays(gl.TRIANGLES, 0, size)
    }
    pen.clearRect(0, 0, w, h)
    if (!moving) drawArrows(m, w, h)
  }
  function drawArrows(m, w, h) {
    const side = Math.min(w, h) / 2
    const paper = p => { const [x, y, z] = apply(m, p), k = side * far / reach / (far - z); return [w / 2 + x * k, h / 2 - y * k] }
    for (const [a, b] of arrows) {
      const flat = places.map(p => p.map(x => Math.abs(x) === 2 ? x * .77 : x)), [p, q] = [flat[a], flat[b]]
      const axis = places[a].findIndex(x => Math.abs(x) === 2), n = [0, 0, 0]; n[axis] = Math.sign(places[a][axis])
      if (apply(m, n)[2] < .2) continue
      const mix = t => p.map((x, i) => x + (q[i] - x) * t), [x0, y0] = paper(mix(-.05)), [x1, y1] = paper(mix(1.1))
      const l = Math.hypot(x1 - x0, y1 - y0), dx = (x1 - x0) / l, dy = (y1 - y0) / l, u = l / 2.3
      const path = new Path2D(); path.moveTo(x0, y0); path.lineTo(x1 - dx * u * .1, y1 - dy * u * .1)
      for (let i = 0; i < arrows.heads; i++) {
        const x = x1 - dx * u * .42 * i, y = y1 - dy * u * .42 * i
        path.moveTo(x - dx * u * .4 - dy * u * .32, y - dy * u * .4 + dx * u * .32); path.lineTo(x, y); path.lineTo(x - dx * u * .4 + dy * u * .32, y - dy * u * .4 - dx * u * .32)
      }
      pen.lineCap = pen.lineJoin = 'round'
      for (const [color, width] of [['#fff', .32], ['#111318', .16]]) { pen.strokeStyle = color; pen.lineWidth = width * u; pen.stroke(path) }
    }
  }
  const redraw = () => { frame ||= requestAnimationFrame(draw) }

  // look at the cube from another side by dragging it
  let grip = null
  handle.addEventListener('pointerdown', e => { grip = [e.clientX, e.clientY]; handle.setPointerCapture(e.pointerId) })
  handle.addEventListener('pointermove', e => {
    if (!grip) return
    view.yaw += (e.clientX - grip[0]) * .011; view.pitch = Math.max(-1.35, Math.min(1.35, view.pitch + (e.clientY - grip[1]) * .011))
    grip = [e.clientX, e.clientY]; onView(true); redraw()
  })
  for (const end of ['pointerup', 'pointercancel']) handle.addEventListener(end, () => { grip = null })
  // a finger on the cube turns the cube and never scrolls the page
  handle.addEventListener('touchmove', e => e.preventDefault(), { passive: false })
  new ResizeObserver(redraw).observe(canvas)
  const calm = matchMedia('(prefers-reduced-motion:reduce)')

  return {
    /// Shows a state; `next` is the turn to point at.
    show(colors, next) {
      moving = null; state = colors; arrows = next ? next.arrows : []; arrows.heads = next && Math.abs(next.quarters) === 2 ? 2 : 1; redraw()
    },
    /// Turns layers, then calls `done`. Asking for something else on the way ends the turn at once.
    turn({ axis, layers, quarters }, done) {
      const mine = moving = { axis, layers, angle: 0 }, goal = quarters * Math.PI / 2, time = calm.matches ? 1 : 300 + 160 * Math.abs(quarters), start = performance.now()
      const step = now => {
        if (moving !== mine) return
        const t = Math.min(1, Math.max(0, now - start) / time)
        mine.angle = goal * (t < .5 ? 4 * t ** 3 : 1 - (2 - 2 * t) ** 3 / 2); draw()
        t < 1 ? requestAnimationFrame(step) : done()
      }
      requestAnimationFrame(step)
    },
    /// Back to the usual point of view.
    reset() {
      const from = { ...view }, start = performance.now(); from.yaw = home.yaw + Math.atan2(Math.sin(from.yaw - home.yaw), Math.cos(from.yaw - home.yaw)); onView(false)
      const step = now => { const t = calm.matches ? 1 : Math.min(1, Math.max(0, now - start) / 350), k = 1 - (1 - t) ** 3; view = { yaw: from.yaw + (home.yaw - from.yaw) * k, pitch: from.pitch + (home.pitch - from.pitch) * k }; if (!moving) draw(); if (t < 1 && !grip) requestAnimationFrame(step) }
      requestAnimationFrame(step)
    },
    set onView(f) { onView = f },
  }
}
