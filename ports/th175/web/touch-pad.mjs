import {launcherInput} from './launcher-input.mjs';

// Standalone page only. The embedded version receives the launcher's own pad.
export function mountTouchPad(canvas) {
  const pad = document.querySelector('#touch-pad');
  const show = document.querySelector('#show-pad');
  const stick = pad.querySelector('#stick'), thumb = stick.querySelector('span');
  const buttons = [...pad.querySelectorAll('[data-action]')];
  const owners = new Map();
  const input = launcherInput((code,down) => {
    const key = code.startsWith('Key') ? code.slice(3).toLowerCase() : code;
    window.dispatchEvent(new KeyboardEvent(down?'keydown':'keyup',{code,key,bubbles:true,cancelable:true}));
  });
  let joystickX=0, joystickY=0, held=0, escapeSerial=0;
  function publish() {
    let mask=0;
    for(const el of owners.values()) if(el!==stick)mask |= Number(el.dataset.action);
    if((mask&16)&&!(held&16))++escapeSerial;
    held=mask;
    for(const el of buttons)el.classList.toggle('pressed',!!(mask & Number(el.dataset.action)));
    input.controls({joystickX,joystickY,actionButtons:mask&15,escapeSerial});
  }
  function move(event) {
    if(owners.get(event.pointerId)!==stick)return;
    const box=stick.getBoundingClientRect(),radius=box.width*.30;
    const dx=event.clientX-box.left-box.width/2,dy=event.clientY-box.top-box.height/2;
    const distance=Math.max(radius,Math.hypot(dx,dy)),x=dx/distance,y=dy/distance;
    thumb.style.transform=`translate(${x*radius}px,${y*radius}px)`;
    joystickX=Math.round(x*32767);joystickY=Math.round(y*32767);
    publish();
  }
  function center() {
    joystickX=joystickY=0;
    stick.classList.remove('pressed');
    thumb.style.transform='';
  }
  function release(event) {
    const el=owners.get(event.pointerId);
    if(!el)return;
    owners.delete(event.pointerId);
    if(el===stick)center();
    publish();
  }
  function clear() {
    owners.clear();center();input.clear();publish();
  }
  for(const el of [stick,...buttons]){
    el.addEventListener('pointerdown',event=>{
      if(event.button!==0||pad.hidden)return;
      event.preventDefault();
      if(el===stick&&stick.classList.contains('pressed'))return;
      canvas.focus({preventScroll:true});
      el.setPointerCapture(event.pointerId);
      owners.set(event.pointerId,el);
      if(el===stick){stick.classList.add('pressed');move(event);}
      else publish();
    });
    for(const type of ['pointerup','pointercancel','lostpointercapture'])el.addEventListener(type,release);
  }
  stick.addEventListener('pointermove',move);
  pad.addEventListener('contextmenu',e=>e.preventDefault());
  for(const type of ['blur','pagehide','resize'])window.addEventListener(type,clear);
  document.addEventListener('visibilitychange',()=>{if(document.hidden)clear();});
  function toggle(enabled) {
    clear();
    document.body.classList.toggle('pad-active',enabled);
    pad.hidden=!enabled;show.hidden=enabled;
    canvas.focus({preventScroll:true});
  }
  show.addEventListener('click',()=>toggle(true));
  pad.querySelector('#hide-pad').addEventListener('click',()=>toggle(false));
  toggle(matchMedia('(pointer: coarse)').matches);
}
