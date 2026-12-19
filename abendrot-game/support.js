// 一次出擊只有一份配額。單人或房主依序受理，隊員只套用房主的結果。
export const limits = Object.freeze({supply:2, recon:2, bomb:1})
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
