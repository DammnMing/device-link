import {generate,defaults} from './generate.js'
import {mkdirSync,writeFileSync} from 'node:fs'
mkdirSync('configs',{recursive:true})
for(const item of generate(...defaults)) for(const [file,value] of Object.entries(item)){
  if(/\.(conf|yaml)$/.test(file)) writeFileSync('configs/'+file,value+'\n')
}