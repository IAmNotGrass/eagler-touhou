#!/usr/bin/env node
// Standalone pad with real Chromium touch contacts, the local Wasm host and local game files.
import assert from 'node:assert/strict';
import {mkdirSync,writeFileSync} from 'node:fs';
import {resolve} from 'node:path';
import {pathToFileURL} from 'node:url';
import {parseArgs} from 'node:util';

const {values:o}=parseArgs({options:{
  url:{type:'string',default:'http://127.0.0.1:8176/'},game:{type:'string'},
  browser:{type:'string'},playwright:{type:'string'},work:{type:'string',default:'work/web-touch-tests'},
}});
const url=new URL(o.url);
if(!o.game||url.protocol!=='http:'||!['127.0.0.1','localhost'].includes(url.hostname))throw Error('Use --game and a loopback --url');
const {chromium}=await import(o.playwright?pathToFileURL(resolve(o.playwright)).href:'playwright');
const browser=await chromium.launch({headless:true,executablePath:o.browser,args:['--autoplay-policy=no-user-gesture-required','--enable-webgl']});
mkdirSync(o.work,{recursive:true});
try{
  const context=await browser.newContext({isMobile:true,hasTouch:true,viewport:{width:844,height:390}});
  await context.route('**/*',r=>new URL(r.request().url()).origin===url.origin?r.continue():r.abort());
  const page=await context.newPage(),cdp=await context.newCDPSession(page);
  const errors=[];
  page.on('pageerror',e=>errors.push(e.message));
  await page.goto(url.href);
  await page.locator('#packages').setInputFiles(['game.exe','data.cga','data.cgb'].map(name=>resolve(o.game,name)));
  await page.locator('#start').tap();
  await page.locator('#touch-pad').waitFor({state:'visible',timeout:180000});
  await page.evaluate(()=>{
    window.edges=[];
    for(const type of ['keydown','keyup'])window.addEventListener(type,e=>edges.push((type==='keydown'?'+':'-')+e.code));
  });
  const touch=(type,...touchPoints)=>cdp.send('Input.dispatchTouchEvent',{type,touchPoints});
  const point=async(selector,id,x=.5,y=.5)=>{
    const box=await page.locator(selector).boundingBox();
    assert.ok(box && box.width>=44 && box.height>=40,selector);
    const {width,height}=page.viewportSize();
    assert.ok(box.x>=0 && box.y>=0 && box.x+box.width<=width+1 && box.y+box.height<=height+1,selector+' off screen');
    return {id,x:box.x+box.width*x,y:box.y+box.height*y};
  };
  const button=(bit,id)=>point(`[data-action="${bit}"]`,id);
  const stick=await point('#stick',1,.73,.27),attack=await button(2,2),water=await button(4,3);
  await touch('touchStart',stick);
  await touch('touchStart',stick,attack);
  await touch('touchStart',stick,attack,water);
  const held=await page.evaluate(()=>edges.slice());
  assert.deepEqual(held,['+ArrowRight','+ArrowUp','+KeyX','+KeyC']);
  await touch('touchMove',{...stick,x:stick.x-80,y:stick.y+33},attack,water);
  await touch('touchCancel');
  const released=await page.evaluate(()=>edges.splice(0));
  for(const key of ['ArrowRight','ArrowUp','ArrowLeft','KeyX','KeyC']){
    assert.equal(released.filter(x=>x==='+'+key).length,1,key);
    assert.equal(released.filter(x=>x==='-'+key).length,1,key);
  }
  await touch('touchStart',await button(8,4));
  await touch('touchEnd');
  assert.deepEqual(await page.evaluate(()=>edges.splice(0)),['+ArrowUp','+KeyZ','-ArrowUp','-KeyZ']);
  const waitFrame=f=>page.waitForFunction(f=>window.th175Module.th175Status.frames>=f,f,{timeout:240000});
  await waitFrame(1800);
  const frame=()=>page.evaluate(()=>window.th175Module.th175Status.frames);
  await page.screenshot({path:resolve(o.work,'landscape.png')});
  for(let i=0;i<3&&await page.evaluate(()=>window.th175Module.th175Status.scene==='title');i++){
    await touch('touchStart',await button(1,5));
    await waitFrame(await frame()+5);
    await touch('touchEnd');
    await waitFrame(await frame()+120);
  }
  const state=await page.evaluate(()=>window.th175Module.th175Status);
  assert.equal(state.phase,'running');assert.notEqual(state.scene,'title');
  assert.ok(await page.evaluate(()=>edges.includes('+KeyZ')&&edges.includes('-KeyZ')));
  await page.setViewportSize({width:390,height:844});
  await page.waitForFunction(()=>matchMedia('(orientation: portrait)').matches);
  for (const bit of [1,2,4,8])await button(bit,1);
  await point('#stick',1);
  await page.screenshot({path:resolve(o.work,'portrait.png')});
  await page.locator('#hide-pad').tap();
  assert.ok(await page.locator('#touch-pad').isHidden());
  await page.locator('#show-pad').tap();
  assert.ok(await page.locator('#touch-pad').isVisible());
  assert.deepEqual(errors,[]);
  writeFileSync(resolve(o.work,'result.json'),JSON.stringify({success:true,held,released,state},null,2));
  console.log('WEB_TOUCH diagonal + attack + water, cancel, jump, title, portrait and landscape passed');
}finally{await browser.close();}
