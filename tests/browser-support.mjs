import { chromium } from 'playwright'
import { execFileSync, spawn } from 'node:child_process'
import { existsSync } from 'node:fs'
import { once } from 'node:events'
import { resolve } from 'node:path'

export async function launch() {
  const mac = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
  const executablePath = process.env.PLAYWRIGHT_EXECUTABLE || (existsSync(mac) ? mac : undefined)
  return chromium.launch({ executablePath, args: process.platform === 'darwin' ? ['--use-angle=metal'] : ['--enable-unsafe-swiftshader'] })
}

export function buildStatic() {
  execFileSync(process.execPath, ['node_modules/astro/bin/astro.mjs', 'build'], { stdio: ['ignore', 'ignore', 'inherit'] })
  execFileSync(process.execPath, ['scripts/check-dist.mjs'], { stdio: 'inherit' })
}

export async function serve(cwd, run) {
  const child = spawn('python3', ['-u', '-m', 'http.server', '0', '--bind', '127.0.0.1', '--directory', resolve(cwd)],
    { stdio: ['ignore', 'pipe', 'pipe'] })
  child.stderr.on('data', () => {})
  try {
    const port = await Promise.race([
      once(child.stdout, 'data').then(([line]) => /port (\d+)/.exec(line)[1]),
      once(child, 'exit').then(() => { throw new Error('Unable to serve ' + cwd) }),
    ])
    return await run('http://127.0.0.1:' + port)
  } finally {
    child.kill()
  }
}

export const group = 'gotta-prompt-them-all'
export const ids = ['gb-studio', 'modretro', 'godot-astra-6-2-oneshot', 'godot-astra-6-3-persistent']
export const oneShot = ids[2]
export const persistent = ids[3]
