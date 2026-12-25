// This module runs in the game frame, or in the extracted standalone ZIP.
const setup = JSON.parse(document.querySelector('#release').textContent)
const canvas = document.querySelector('canvas')
const abort = new AbortController()
const embedded = parent !== window
const panel = document.querySelector('#startup')
const meter = panel.querySelector('progress')
const notice = document.querySelector('#storage')
const files = new Map()
const urls = new Map()
let failed = false
let preparing = false
let loaded = 0
let measurable = true
const total = setup.assets.reduce((sum, file) => sum + file.bytes, 0)

function report(type, data = {}) {
  if (embedded) parent.postMessage({ channel: 'slop-games', type, ...data }, location.origin)
}

function progress(delta) {
  if (failed) return
  if (delta == null) measurable = false
  loaded += delta ?? 0
  preparing = loaded === total
  if (preparing || !measurable) meter.removeAttribute('value')
  else meter.value = loaded / total
  panel.querySelector('span').textContent = preparing ? 'Starting game…' : 'Downloading…'
  report(preparing ? 'starting' : 'progress', { loaded, total: measurable ? total : 0 })
}

function fail(message) {
  if (failed) return
  failed = true
  abort.abort()
  panel.hidden = false
  meter.hidden = true
  panel.querySelector('span').textContent = message
  panel.querySelector('button').hidden = false
  report('error', { message })
}

function temporary() {
  notice.hidden = embedded
  report('storage')
}

function ready() {
  if (failed) return
  panel.hidden = true
  canvas.dataset.ready = 'true'
  if (!embedded) canvas.focus({ preventScroll: true })
  report('ready')
}

function url(name) {
  if (!urls.has(name)) {
    const type = name.endsWith('.js') ? 'text/javascript' : 'application/octet-stream'
    urls.set(name, URL.createObjectURL(new Blob([files.get(name)], { type })))
  }
  return urls.get(name)
}

function script(name) {
  return new Promise((resolve, reject) => {
    const element = document.createElement('script')
    element.onload = resolve
    element.onerror = () => reject(new Error('Could not start ' + name))
    element.src = url(name)
    document.body.append(element)
  })
}

function saveCartridge(value) {
  try { localStorage.setItem(setup.key, value) } catch { temporary() }
}

function loadCartridge() {
  try {
    const key = setup.key + ':probe'
    localStorage.setItem(key, '1')
    localStorage.removeItem(key)
    return JSON.parse(localStorage.getItem(setup.key))
  } catch {
    temporary()
    return null
  }
}

// The engine's virtual file system stays at /userfs. The database backing it
// has a stable per-game name, independent of the URL and Godot project title.
window.GameFrame = {
  key: setup.key, ready, fail, temporary, url, saveCartridge, loadCartridge,
  get(name) {
    const data = files.get(name)
    if (!data) throw new Error('Missing game file ' + name)
    return data
  },
  async response(name) {
    const type = name.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream'
    return new Response(this.get(name), { headers: { 'Content-Type': type } })
  },
}

panel.querySelector('button').onclick = () => location.reload()
window.addEventListener('error', event => fail(event.message || 'The game stopped unexpectedly.'))
window.addEventListener('unhandledrejection', event =>
  fail(event.reason?.message || 'The engine could not start in this browser.'))
window.addEventListener('keydown', event => {
  if (embedded && (event.key === 'F2' || (event.shiftKey && event.key === 'Escape'))) {
    event.preventDefault()
    event.stopImmediatePropagation()
    report('manual')
  }
}, true)
window.addEventListener('pagehide', event => {
  if (!event.persisted) for (const link of urls.values()) URL.revokeObjectURL(link)
})
canvas.addEventListener('contextmenu', event => event.preventDefault())
canvas.addEventListener('webglcontextlost', () => fail('Graphics connection lost. Try again with hardware acceleration enabled.'))

async function launch() {
  if (location.protocol === 'file:') throw new Error('Start a local web server as described in PLAY.txt.')
  if (typeof WebAssembly === 'undefined') throw new Error('Use a browser with WebAssembly enabled.')
  if (setup.player === 'godot') {
    const gl = document.createElement('canvas').getContext('webgl2')
    if (!gl) throw new Error('This game needs WebGL 2. Enable hardware acceleration or try another browser.')
    gl.getExtension('WEBGL_lose_context')?.loseContext()
  }
  progress(0)
  await Promise.all(setup.assets.map(async file => {
    let data = await receive(file, progress, abort.signal, setup.standalone ? Infinity : PAGES_LIMIT)
    if (file.decoded) {
      if (typeof DecompressionStream === 'undefined')
        throw new Error('This browser cannot decompress the game. Try a current browser or the standalone download.')
      const stream = new Blob([data]).stream().pipeThrough(new DecompressionStream('gzip'))
      data = await verifyBytes(new Uint8Array(await new Response(stream).arrayBuffer()), file.decoded)
    }
    files.set(file.name, data)
  }))
  if (setup.player === 'binjgb') {
    await script('binjgb.js')
    await script('cartridge.js')
  } else {
    await script('index.js')
    await startGodot()
    files.delete('index.wasm')
    files.delete('index.pck')
  }
}

launch().catch(error => fail(error.message))
