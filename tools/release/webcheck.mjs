// 用瀏覽器打開線上的網頁版，等 45 秒，印出錯誤數並截圖。用法：node tools/release/webcheck.mjs 截圖.png
import { createRequire } from 'module'
const { chromium } = createRequire('/')('playwright')
const b = await chromium.launch()
const p = await b.newPage({ viewport: { width: 900, height: 420 } })
const errs = []
p.on('console', m => { if (m.type() === 'error') errs.push(m.text().slice(0, 200)) })
p.on('pageerror', e => errs.push(String(e).slice(0, 200)))
await p.goto('https://ryoushiro0329.github.io/abendrot/abendrot-godot/web/', { waitUntil: 'load', timeout: 90000 })
await p.waitForTimeout(45000)
await p.screenshot({ path: process.argv[2] })
console.log('錯誤', errs.length, JSON.stringify(errs.slice(0, 4)))
await b.close()
