// 一次出擊只有一份配額。單人或房主依序受理，隊員只套用房主的結果。
export const limits = Object.freeze({supply:2, recon:2, bomb:1})
// 支援飛機血量與航速：運輸機皮厚較慢、轟炸機裝甲均衡、偵察機高速較脆
export const aircraftSpecs = Object.freeze({
 supply: Object.freeze({hp:260, speed:32}),
 bomb:   Object.freeze({hp:220, speed:38}),
 recon:  Object.freeze({hp:110, speed:52}),
})
// 敵方防空火力對支援機的射程、射擊間隔與單發／單輪傷害
export function aaProfile(id, kind) {
 if (id === 'flak88') return {range:260, cd:2.2,  dmg:85, big:true}
 if (id === 'opel')   return {range:180, cd:0.42, dmg:20, big:false}
 if (id === 'fv38' || kind === 'q') return {range:150, cd:0.16, dmg:7, big:false}
 return null
}
export function supportLedger() {
 const remaining = {...limits}, requests = new Set()
 function dispatch(order, launch) {
  const {id, type, col, row} = order
  if (requests.has(id) || !Object.hasOwn(limits,type) || remaining[type]<=0) return false
  if (!Number.isInteger(col)||col<0||col>=10||!Number.isInteger(row)||row<0||row>=15) return false
  if (!launch(order)) return false
  requests.add(id)
  remaining[type]--
  return true
 }
 return {remaining,dispatch}
}
