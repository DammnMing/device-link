import {readFileSync as read,writeFileSync,mkdirSync,existsSync} from 'node:fs'
import {posix,resolve} from 'node:path'
import {pathToFileURL} from 'node:url'
import {marked} from 'marked'
import {chromium} from 'playwright-core'
const files=['README.md','docs/beginner.md','QUICKSTART.md','docs/vps.md','docs/windows.md','docs/mihomo.md','docs/subscription.md','docs/link.md','docs/two-machines.md','docs/operations.md','docs/maintenance.md','docs/home-tcp.md','docs/retirement.md','tests/README.md','tests/skill-cases.md','SKILL.md','CHANGELOG.md','ROADMAP.md']
const get=f=>read(f,'utf8')
let nav='',body=''
for(const [i,file] of files.entries()){
 const md=get(file).replace(/^---[\s\S]+?---\r?\n/,'')
 const title=file==='SKILL.md'?'附录 · Agent 工作指南':md.match(/^# (.+)/m)[1]
 const html=marked.parse(md).replace(/href="([^"]+\.md)"/g,(_,f)=>{
   const index=files.indexOf(posix.join(posix.dirname(file),f))
   if(index<0)throw Error(file+' → '+f)
   return 'href="#s'+index+'"'
 })
 nav+='<a href="#s'+i+'"><small>'+String(i).padStart(2,'0')+'</small>'+title+'</a>'
 body+='<article id="s'+i+'"><b> T3 / '+String(i).padStart(2,'0')+'</b>'+html+'</article>'
}
mkdirSync('dist',{recursive:true})
const out='dist/T3-Guide.html'
writeFileSync(out,get('tools/layout.html').replace('<!--NAV-->',()=>nav).replace('<!--BODY-->',()=>body).replace('/*GEN*/',()=>get('tools/generate.js').replaceAll('export ','')))
const browser=await chromium.launch({executablePath:process.env.BROWSER||'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe'})
try{
 const page=await browser.newPage()
 page.setDefaultTimeout(5000)
 const errors=[]
 page.on('pageerror',e=>errors.push(e.message))
 await page.goto(pathToFileURL(resolve(out)).href)
 await page.locator('summary').first().click()
 await page.fill('input[name="p0"]','vps.example.net')
 if(!(await page.innerText('#out')).includes('HostName vps.example.net'))throw Error('form')
 await page.fill('input[name="p0"]','bad host')
 if(await page.locator('#out pre').count())throw Error('invalid input')
 await page.fill('#find','PermitListen')
 if(!await page.locator('nav a:visible').count() || await page.locator('nav a:visible').count()===files.length)throw Error('search')
 await page.fill('#find','')
 await page.reload()
 await page.setViewportSize({width:390,height:844})
 if(await page.evaluate(()=>document.documentElement.scrollWidth>innerWidth))throw Error('mobile overflow')
 if(errors.length)throw Error(errors.join())
 await page.pdf({path:'dist/T3-Guide.pdf',format:'A4',printBackground:true,displayHeaderFooter:true,headerTemplate:'<span></span>',footerTemplate:'<div style="font:9px sans-serif;width:100%;text-align:center">T3 / SELF-HOSTED TUNNEL　 ·　<span class="pageNumber"></span> / <span class="totalPages"></span></div>',margin:{top:'16mm',bottom:'18mm',left:'17mm',right:'17mm'}})
 console.log(files.length+' documents · offline HTML and PDF passed')
}finally{await browser.close()}