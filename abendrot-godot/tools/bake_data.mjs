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
// 說明文字和這一版的實際作用不一樣的，在這裡改寫（[原文, 改成]）。舊版的檔案不動；原文找不到就停下來，免得悄悄失效
const TEXT = {
  s4: ['被你機砲打中的敵人，隊友對它的傷害 +6%。單人也會顯示標記。', '被你機砲打中的敵人會標記 8 秒：不管多遠，畫面和小地圖上都看得到它；支援轟炸對它的傷害 +6%。'],
  f5: ['鎖定時依目前彈種的實際彈速計算前置量。', '鎖定時依目前彈種的實際彈速計算前置量，打移動目標時的估算誤差降到三分之一。'],
  mesh: ['火箭、飛彈打在側面時，提前引爆的機率提高，傷害 -30%；被機砲打幾輪就破。', '火箭、飛彈在側面爆炸時傷害 -30%，機砲打在側面的裝甲板也 -30%；側面多挨幾發就破。'],
  fr: ['正面裝甲厚度 +18', '車體與裝甲板厚度 +18', '正面厚度 +20', '車體與裝甲板厚度 +20', '正面厚度 +22', '車體與裝甲板厚度 +22'],
  cz: ['44 技術點', '44 張補給券'],
  de: ['鎖定切換更快', '換鎖定目標時準圈只放大一半'],
  a5: ['維修背包每組回復 30%→38%。', '大修時每份備件修回的車體 25%→32%。'],
  aY: ['維修背包使用次數 3→4 組，維修時間 4→3 秒；連線時靠近 10 公尺內的隊友，隊友也能回復 15%。', '停擺後的應急修復與停車大修都快 25%；掛維修背包時多帶的備件 3→4 份。'],
  tools: ['維修背包和補彈背包的作業時間縮短 25%，需搭配其中一種背包。', '停車大修快 25%；掛彈藥背包時，補彈作業時間也縮短 25%。'],
}
const reword = (id, s) => {
  const t = TEXT[id] || []
  for (let i = 0; i < t.length; i += 2) if (s.includes(t[i])) { s = s.replace(t[i], t[i + 1]); done.add(t[i]) }
  return s
}
const done = new Set()
for (const b of tree) for (const q of b.nodes) q.d = reword(q.id, q.d)
writeFileSync(join(here, '../assets/data/talents.json'), JSON.stringify(tree))
const national = Object.fromEntries(P.nationalParts.map(p => [p.id, p]))
const slots = P.SUBK.map(k => ({ k, n: P.SUB[k].n, o: P.SUB[k].o.map(o => ({ id: o.id, n: o.n, d: reword(o.id, o.d), w: P.SUB[k].w[o.id] || 0, cost: P.SUB[k].cost[o.id] || 0, rank: P.SUB[k].rank[o.id] || 0, fx: national[o.id] ? Object.entries(national[o.id].effects) : null })) }))
const kits = P.KIT_IDS.map(id => { const K = P.KITS[id]; return { id, n: K.n, ab: K.ab, d: K.d.map(s => reword(id, s)), w: K.w, cost: P.kitCost(id), mk: [1, 2, 3].map(m => { const o = P.kitOf(id, m, true); delete o.id; delete o.mk; delete o.w; delete o.alive; return o }) } })
writeFileSync(join(here, '../assets/data/fittings.json'), JSON.stringify({ slots, kits, kit_rank: P.KIT_RANK, mk_rank: P.MK_RANK, mk_cost: P.MK_COST, mk_sort: P.MK_SORT }))
for (const t of Object.values(TEXT)) for (let i = 0; i < t.length; i += 2) if (!done.has(t[i])) { console.error('說明改寫找不到原文：' + t[i]); process.exitCode = 1 }
console.log('天賦', tree.reduce((a, b) => a + b.nodes.length, 0), '個；細部改裝', slots.map(s => s.k + ' ' + s.o.length).join('、'), '；套件', kits.length)
