import assert from 'node:assert/strict'
import {supportLedger} from '../abendrot-game/support.js'
const squad=supportLedger(), order={type:'bomb',col:2,row:3}
assert.equal(squad.dispatch({...order,id:'A/1'},()=>false),false)
const sent=['A/2','B/1','C/1','D/1'].map(id=>squad.dispatch({...order,id},()=>true))
assert.deepEqual(sent,[true,false,false,false])
assert.deepEqual(squad.remaining,{supply:2,recon:2,bomb:0})
const recon={...order,type:'recon',id:'B/2'}
assert(squad.dispatch(recon,()=>true))
assert(!squad.dispatch(recon,()=>true))
assert.equal(squad.remaining.recon,1)
