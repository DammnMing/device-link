import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {generate,defaults} from '../tools/generate.js'
const pair=generate(...defaults)
for(const d of pair)for(const [k,v] of Object.entries(d)){
 if(/\.(conf|yaml)$/.test(k))assert.equal(readFileSync('configs/'+k,'utf8').trimEnd().replaceAll('\r',''),v)
}
for(const [i,value] of [[0,'host\nHost *'],[1,'0'],[2,'b'],[6,'3774'],[8,'3773'],[9,'99999']]){
 const bad=defaults.slice();bad[i]=value;assert.throws(()=>generate(...bad))
}
const [a,b]=generate('example.net','2222','left','right','4455','5566','7771','7772','17771','17772')
assert.match(a['A.conf'],/RemoteForward 127.0.0.1:7771 127.0.0.1:4455/)
assert.match(b['B.yaml'],/address: 127.0.0.1:17771\s+target: 127.0.0.1:7771/)
console.log('examples and validation passed')