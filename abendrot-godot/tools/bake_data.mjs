// 把舊版 prog.js 的資料表轉成遊戲讀的資料檔：天賦（assets/data/talents.json）、細部改裝與國籍件與野戰套件（assets/data/fittings.json）。
// 用法：node tools/bake_data.mjs      只在舊版資料有更新時才跑
import { writeFileSync, readFileSync, mkdtempSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { pathToFileURL, fileURLToPath } from 'node:url'
const here = fileURLToPath(new URL('.', import.meta.url))
const dir = mkdtempSync(join(tmpdir(), 'prog-'))      // 舊版資料夾沒有標成模組，複製成 .mjs 再載入
writeFileSync(join(dir, 'prog.mjs'), readFileSync(join(here, '../../abendrot-game/prog.js')))
const P = await import(pathToFileURL(join(dir, 'prog.mjs')).href)
const tree = P.SK.map(b => ({ k: b.k, n: b.n, d: b.d, nodes: b.nodes.map(q => ({ id: q.id, n: q.n, ab: q.ab || '', d: q.d, c: q.c, r: q.r || [], ex: q.ex || '', any: q.any ? 1 : 0, core: q.core ? 1 : 0, tier: q.tier || 0 })) }))
writeFileSync(join(here, '../assets/data/talents.json'), JSON.stringify(tree))
const national = Object.fromEntries(P.nationalParts.map(p => [p.id, p]))
const slots = P.SUBK.map(k => ({ k, n: P.SUB[k].n, o: P.SUB[k].o.map(o => ({ id: o.id, n: o.n, d: o.d, w: P.SUB[k].w[o.id] || 0, cost: P.SUB[k].cost[o.id] || 0, rank: P.SUB[k].rank[o.id] || 0, fx: national[o.id] ? Object.entries(national[o.id].effects) : null })) }))
const kits = P.KIT_IDS.map(id => { const K = P.KITS[id]; return { id, n: K.n, ab: K.ab, d: K.d, w: K.w, cost: P.kitCost(id), mk: [1, 2, 3].map(m => { const o = P.kitOf(id, m, true); delete o.id; delete o.mk; delete o.w; delete o.alive; return o }) } })
writeFileSync(join(here, '../assets/data/fittings.json'), JSON.stringify({ slots, kits, kit_rank: P.KIT_RANK, mk_rank: P.MK_RANK, mk_cost: P.MK_COST, mk_sort: P.MK_SORT }))
console.log('天賦', tree.reduce((a, b) => a + b.nodes.length, 0), '個；細部改裝', slots.map(s => s.k + ' ' + s.o.length).join('、'), '；套件', kits.length)
