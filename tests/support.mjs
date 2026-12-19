import assert from 'node:assert/strict'
import {supportLedger,aircraftSpecs,aaProfile} from '../abendrot-game/support.js'
const squad=supportLedger(), order={type:'bomb',col:2,row:3}
assert.equal(squad.dispatch({...order,id:'A/1'},()=>false),false)
const sent=['A/2','B/1','C/1','D/1'].map(id=>squad.dispatch({...order,id},()=>true))
assert.deepEqual(sent,[true,false,false,false])
assert.deepEqual(squad.remaining,{supply:2,recon:2,bomb:0})
const recon={...order,type:'recon',id:'B/2'}
assert(squad.dispatch(recon,()=>true))
assert(!squad.dispatch(recon,()=>true))
assert.equal(squad.remaining.recon,1)
// 血量：運輸機 > 轟炸機 > 偵察機；航速：偵察機 > 轟炸機 > 運輸機
assert(aircraftSpecs.supply.hp>aircraftSpecs.bomb.hp&&aircraftSpecs.bomb.hp>aircraftSpecs.recon.hp)
assert(aircraftSpecs.recon.speed>aircraftSpecs.bomb.speed&&aircraftSpecs.bomb.speed>aircraftSpecs.supply.speed)
// 防空砲對空威力與射程：88 高砲 > 3.7 公分快砲 > 四聯裝 2 公分
const f88=aaProfile('flak88','e'),op=aaProfile('opel','e'),fv=aaProfile('fv38','e'),lq=aaProfile(undefined,'q')
assert(f88.dmg>op.dmg&&op.dmg>fv.dmg&&fv.dmg===lq.dmg)
assert(f88.range>op.range&&op.range>fv.range)
assert.equal(aaProfile('c677','e'),null)

