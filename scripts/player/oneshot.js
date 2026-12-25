async function startGodot() {
  function resize() {
    const { width, height } = canvas.getBoundingClientRect()
    const scale = Math.min(devicePixelRatio || 1, 1440 / width, 900 / height)
    canvas.width = Math.round(width * scale)
    canvas.height = Math.round(height * scale)
  }
  resize()
  new ResizeObserver(resize).observe(canvas)
  const engine = new Engine(setup.config)
  await engine.startGame({ canvas, onExit: () => fail('The game stopped. Try again to reload your last save.') })
  requestAnimationFrame(() => requestAnimationFrame(ready))
}
