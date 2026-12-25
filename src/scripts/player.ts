const player = document.querySelector<HTMLElement>('#player')!
const play = player.querySelector<HTMLButtonElement>('#play-game')!
const loading = player.querySelector<HTMLElement>('#loading')!
const progress = loading.querySelector('progress')!
const loadingLabel = loading.querySelector<HTMLElement>('[role="status"]')!
const percent = loading.querySelector<HTMLElement>('#percent')!
const fullscreen = player.querySelector<HTMLButtonElement>('#fullscreen')!
const tools = player.querySelector<HTMLElement>('.tools')!
const reveal = tools.querySelector<HTMLButtonElement>('.reveal')!
const manual = document.querySelector<HTMLElement>('#manual')!
const resume = document.querySelector<HTMLButtonElement>('#resume')!
const failure = player.querySelector<HTMLElement>('#failure')!
const temporary = player.querySelector<HTMLElement>('#temporary')!
const total = Number(player.dataset.total)
const entry = Number(player.dataset.entryBytes)
let frame: HTMLIFrameElement | null = null
let timeout: number
let inManual = false

function showTools(open: boolean) {
  tools.classList.toggle('open', open)
  reveal.setAttribute('aria-expanded', String(open))
  reveal.setAttribute('aria-label', open ? 'Hide player controls' : 'Show player controls')
}

function focusGame() {
  if (!frame || player.dataset.state !== 'playing') return
  frame.contentWindow?.focus()
  frame.contentDocument?.querySelector('canvas')?.focus({ preventScroll: true })
}

function returnToGame() {
  inManual = false
  player.scrollIntoView({ block: 'start', behavior: 'instant' })
  showTools(false)
  if (player.dataset.state === 'playing') focusGame()
  else if (play.disabled) fullscreen.focus({ preventScroll: true })
  else play.focus({ preventScroll: true })
}

async function readManual() {
  inManual = true
  if (document.fullscreenElement) await document.exitFullscreen().catch(() => {})
  manual.focus({ preventScroll: true })
  manual.scrollIntoView({ block: 'start', behavior: 'instant' })
  showTools(false)
}

function stop(message: string) {
  clearTimeout(timeout)
  frame?.remove()
  frame = null
  player.dataset.state = 'error'
  failure.textContent = /Failed to fetch|Request failed|NetworkError|Load failed/i.test(message)
    ? 'A game file couldn’t load. Check your connection and try again.'
    : message
  failure.hidden = false
  play.querySelector('span')!.textContent = 'Try again'
  play.disabled = false
  loading.hidden = true
  temporary.hidden = true
  resume.querySelector('span')!.textContent = 'Back to player'
  if (!inManual) play.focus({ preventScroll: true })
}

function waiting(message: string) {
  progress.removeAttribute('value')
  loadingLabel.textContent = message
  percent.textContent = ''
}

function watchdog() {
  clearTimeout(timeout)
  timeout = window.setTimeout(() => stop('The game took too long to start. Check your connection and try again.'), 120_000)
}

function start() {
  if (frame) return
  inManual = false
  play.disabled = true
  failure.hidden = true
  player.dataset.state = 'loading'
  loading.hidden = false
  waiting('Opening player…')
  frame = document.createElement('iframe')
  frame.title = player.dataset.name + ' game'
  frame.allow = 'autoplay; gamepad'
  frame.allowFullscreen = true
  frame.src = player.dataset.url!
  frame.addEventListener('error', () => stop('Could not open the game. Check your connection and try again.'))
  frame.addEventListener('load', event => {
    if (event.target !== frame) return
    if (!frame?.contentDocument?.getElementById('release'))
      stop('The game files could not be opened. Check your connection and try again.')
  })
  watchdog()
  player.prepend(frame)
}

window.addEventListener('message', event => {
  if (!frame || event.source !== frame.contentWindow || event.origin !== location.origin ||
      event.data?.channel !== 'slop-games') return
  const data = event.data
  switch (data.type) {
    case 'progress': {
      watchdog()
      if (data.total + entry !== total || !Number.isFinite(data.loaded)) {
        waiting('Downloading…')
        break
      }
      const value = Math.min(total, Math.max(0, data.loaded + entry))
      progress.value = value
      loadingLabel.textContent = 'Downloading…'
      percent.textContent = Math.floor(value * 100 / total) + '%'
      break
    }
    case 'starting':
      watchdog()
      waiting('Starting game…')
      break
    case 'storage':
      temporary.hidden = false
      break
    case 'ready':
      clearTimeout(timeout)
      player.dataset.state = 'playing'
      loading.hidden = true
      resume.querySelector('span')!.textContent = 'Resume game'
      if (inManual && document.activeElement === frame) manual.focus({ preventScroll: true })
      if (!inManual && player.getBoundingClientRect().bottom > window.innerHeight / 2) focusGame()
      break
    case 'error':
      stop(data.message || 'The game stopped. Check your connection and try again.')
      break
    case 'manual':
      void readManual()
      break
  }
})

play.addEventListener('click', start)
resume.addEventListener('click', returnToGame)
document.querySelectorAll('[data-manual]').forEach(link => link.addEventListener('click', event => {
  event.preventDefault()
  void readManual()
}))
document.addEventListener('keydown', event => {
  if (event.key === 'F2') {
    event.preventDefault()
    if (inManual || player.getBoundingClientRect().bottom < window.innerHeight / 2) returnToGame()
    else void readManual()
  }
  if (event.key === 'Escape' && tools.contains(document.activeElement)) {
    showTools(false)
    focusGame()
  }
})
reveal.addEventListener('click', () => {
  const open = !tools.classList.contains('open')
  showTools(open)
  if (!open) focusGame()
})
window.addEventListener('blur', () => {
  if (player.dataset.state === 'playing') showTools(false)
})
if (document.fullscreenEnabled) {
  fullscreen.hidden = false
  fullscreen.addEventListener('click', async () => {
    try {
      if (document.fullscreenElement) await document.exitFullscreen()
      else await player.requestFullscreen()
      showTools(false)
      focusGame()
    } catch {
      const warning = player.querySelector<HTMLElement>('#fullscreen-error')!
      warning.hidden = false
      window.setTimeout(() => { warning.hidden = true }, 5500)
    }
  })
  document.addEventListener('fullscreenchange', () => {
    fullscreen.setAttribute('aria-label', document.fullscreenElement ? 'Exit fullscreen' : 'Enter fullscreen')
  })
}
