const assert=require('node:assert/strict'),fs=require('node:fs'),path=require('node:path'),http=require('node:http');
const {chromium}=require(process.argv[2]||'playwright');
const root=path.resolve(__dirname,'..');
const html=fs.readFileSync(path.join(root,'src/mobile/index.html'),'utf8');
const {policy}=JSON.parse(fs.readFileSync(path.join(root,'build/tests/http-security.json'),'utf8').replace(/^\uFEFF/,''));
const sample={timestamp:new Date().toISOString(),source:'<img src=x onerror="window.__injected=1">',modules:['ram','timer'],ramUsedMB:1000,ramTotalMB:4000,cores:[],timerControl:false,timer:{configured:false,status:'idle',remaining:0}};
let stall=false,pending=0,maximumPending=0;
const server=http.createServer((req,res)=>{
 res.setHeader('Content-Security-Policy',policy);
 if(req.url.endsWith('/status')){
  pending++;maximumPending=Math.max(maximumPending,pending);res.once('close',()=>pending--);
  res.setHeader('Content-Type','application/json');
  if(stall){return}
  res.end(JSON.stringify(sample));return
 }
 res.setHeader('Content-Type','text/html; charset=utf-8');
 res.end(html.replace('</body>','<script>window.__injected=1</script></body>'));
});
(async()=>{
 await new Promise(r=>server.listen(0,'127.0.0.1',r));let browser;
 try{
  browser=await chromium.launch({headless:true,channel:'msedge'});
  const page=await browser.newPage({viewport:{width:393,height:852}});
  await page.goto(`http://127.0.0.1:${server.address().port}/m/fixture/`);
  await page.waitForFunction(()=>document.querySelector('#ramValue')?.textContent==='25%');
  assert.equal(await page.evaluate(()=>window.__injected),undefined,'unexpected inline script executed');
  assert.equal(await page.locator('img[onerror]').count(),0,'sensor text became HTML');
  await page.getByRole('button',{name:'Configurar',exact:true}).click();
  await page.locator('#alarmSound').selectOption('custom');
  await page.locator('#alarmFile').setInputFiles(path.join(root,'src/mobile/sounds/timer-4.mp3'));
  await page.waitForFunction(()=>alarm.blobUrl?.startsWith('blob:'));
  await page.evaluate(()=>{alarm.audio.muted=true});
  await page.locator('#alarmPreview').click();
  await page.waitForFunction(()=>alarm.armed&&!alarm.audio.paused);
  await page.locator('#alarmPreview').click();
  assert(await page.evaluate(()=>alarm.audio.paused),'preview did not stop');
  stall=true;maximumPending=0;
  await page.waitForFunction(()=>polling);
  await page.waitForTimeout(2200);
  assert.equal(maximumPending,1,'slow network caused overlapping polls');
  await page.waitForFunction(()=>document.querySelector('#status').textContent.startsWith('Sin conexión'),{timeout:8000});
  stall=false;sample.ramUsedMB=2000;
  await page.waitForFunction(()=>document.querySelector('#ramValue').textContent==='50%',{timeout:8000});
  console.log('PASS: actual CSP permits local MP3, blocks script/HTML injection; preview stop, single-flight timeout and network recovery.');
 }finally{if(browser)await browser.close();await new Promise(r=>server.close(r))}
})().catch(e=>{console.error(e);process.exitCode=1});
