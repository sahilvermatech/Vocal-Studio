
const $=id=>document.getElementById(id), post=(cmd,arg='',opts={})=>window.webkit.messageHandlers.studio.postMessage({cmd,arg,opts})
const esc=s=>String(s??'').replace(/[&<>"']/g,x=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[x]))
const paths={
wave:'M2 11v2m4-6v10m4-15v20m4-16v12m4-14v16m4-10v4',
mic:'M9 5a3 3 0 0 1 6 0v7a3 3 0 0 1-6 0zM5 10v2a7 7 0 0 0 14 0v-2m-7 9v3m-4 0h8',
grid:'M3 3h7v7H3zM14 3h7v7h-7zM3 14h7v7H3zM14 14h7v7h-7z',
spark:'M10 4q1 8 9 9-8 1-9 9-1-8-9-9 8-1 9-9zM19 1v6m-3-3h6',
folder:'M2 6q0-2 2-2h5l3 3h8q2 0 2 2v9q0 2-2 2H4q-2 0-2-2zM2 10h20',
edit:'M4 3v18M20 3v18M8 9v6m4-10v14m4-11v8',
send:'M3 4l18 8-18 8 4-8zM7 12h14',
sun:'M17 12a5 5 0 1 1-10 0 5 5 0 1 1 10 0M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1 1m12 12 1 1M5 19l1-1M18 6l1-1',
moon:'M21 14A9.5 9.5 0 0 1 10 3 9.5 9.5 0 1 0 21 14z',
check:'M4 12l5 5L20 6', headphones:'M3 17v-5a9 9 0 0 1 18 0v5M3 14h4v7H5q-2 0-2-2zM21 14h-4v7h2q2 0 2-2z',
film:'M3 5h18v14H3zM10 9v6l5-3z',brief:'M3 7h18v13H3zM8 7V4h8v3M3 12q9 5 18 0m-9 1v3',
sliders:'M3 7h8m5 0h5M3 17h4m5 0h9M11 4h5v6h-5zM7 14h5v6H7z',
play:'M6 4l13 8-13 8z',pause:'M8 5v14m8-14v14',save:'M12 3v12m-5-5 5 5 5-5M3 15v5h18v-5',
arrow:'M4 12h16m-6-6 6 6-6 6',plus:'M12 4v16M4 12h16',undo:'M9 5l-6 6 6 6M3 11h11q7 0 7 8',redo:'M15 5l6 6-6 6M21 11H10q-7 0-7 8'
}
const ico=(id)=>`<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="${paths[id]}"/></svg>`
const navs=[['wave','Studio','Recording studio','Check your sound, choose a preset and start recording.'],['grid','Voice presets','Voice presets','Choose a starting sound. Adjust it in the studio and save your own version.'],['spark','Mic setup','Mic setup','Tune your mic to your voice and the room in 18 seconds.'],['folder','Recordings','Recordings','Original and enhanced audio stay together on your Mac.'],['edit','Editor','Audio editor','Compare, cut and master a copy. Your two original files stay untouched.'],['send','Virtual mic','Virtual microphone','Send your enhanced voice to calls, livestreams and recording apps.'],['sliders','Settings','Settings & help','Manage your workspace, audio and keyboard shortcuts.']]
const presets=[
['Studio Pro','Clear and balanced','wave','#6fa7ff',69,36,42,54,34,52,54,24],
['Premium Podcast','Warm and intimate','headphones','#c499ff',55,68,65,43,32,62,60,25],
['Founder Voice','Confident and direct','brief','#65d7bd',74,51,49,57,42,56,58,28],
['YouTube Creator','Bright and energetic','film','#ffa371',85,40,39,47,32,58,67,19],
['Educator','Clear for long lessons','mic','#75bafd',65,35,46,44,32,65,54,39],
['Radio Host','Full and present','wave','#d096ff',76,82,56,56,47,65,65,14],
['Cinematic','Deep and spacious','film','#ffa371',51,77,62,44,18,47,46,30],
['Commercial','Punchy and precise','spark','#ffab9c',85,55,43,50,43,63,68,12],
['Natural Voice','Light processing','mic','#65d7bd',37,22,46,22,14,29,39,83],
['Meeting Pro','Prioritises speech','brief','#6fa7ff',77,18,36,85,78,50,59,12],
['Voiceover Pro','Clean and detailed','headphones','#c499ff',77,45,51,62,43,73,56,20],
['Short-Form Creator','Upfront and punchy','film','#ffa371',82,55,43,64,44,72,73,13],
['Soft Voice','Gentle and smooth','moon','#9a9cfa',43,32,66,33,23,75,49,46],
['Untreated Room','Tames room tails','sliders','#67c8e8',68,19,37,88,88,53,50,6],
['My Signature Voice','Personal calibration','spark','#65d7bd',69,36,42,54,34,52,54,24]]
const simple=[['clarity','Clarity','Bring words forward'],['depth','Depth','Add low-end weight'],['warmth','Warmth','Soften a thin voice'],['noise','Noise reduction','Quiet the gaps between words'],['room','Room control','Reduce lingering sound after speech'],['smooth','Smoothness','Soften sharp S sounds'],['volume','Volume','Adjust output loudness'],['natural','Naturalness','Blend in the unprocessed mic']]
const expert=[['trim','Input trim','Software gain before compression',-18,18,' dB'],['hp','Low cut','Remove low rumble',35,180,' Hz'],['gate','Gate threshold','Set just above the room noise',-72,-22,' dB'],['air','Air','Boost or soften treble',-6,6,' dB'],['threshold','Compressor threshold','Where loud words get softer',-40,-4,' dB'],['ratio','Compression ratio','Even out your voice',1,8,':1'],['attack','Attack','Speed of compression',1,80,' ms'],['release','Release','Return to normal gain',40,500,' ms'],['ceiling','Limiter ceiling','Maximum output peak',-9,-1,' dB'],['pop','Plosive control','Reduce strong low bursts'],['drive','Saturation','Add harmonic colour'],['breath','Breath control','Soften quiet airy sounds']]
let pref={mode:'Simple',choice:0,custom:[],light:false},page=0,live={route:'Off'},dev={},m={},takes=[],selected=null,tracks=[],wave=[],lastTip=0,tip='',ready=false,series=[],pending=false
function items(){return [...presets,...pref.custom]}
function params(index){
 const row=items()[index]||presets[0]
 if(index>=15 && row[4])return {...row[4]}
 const p={hp:75,gate:-50,trim:0,air:1,ratio:3,threshold:-22,attack:10,release:130,ceiling:-2,pop:45,drive:15,breath:30,auto:1,click:1,hum:50}
 simple.forEach(([key],i)=>p[key]=row[i+4])
 if([5,7,11].includes(index))Object.assign(p,{ratio:4,attack:6,drive:28})
 if(index===8)Object.assign(p,{auto:0,ratio:1.5,drive:0,air:0})
 if([9,13].includes(index))Object.assign(p,{hp:110,gate:-44})
 if(index===14)Object.assign(p,pref.profile?.settings||{})
 return p
}
function save(){post('prefs','',pref)}
function sync(){post('settings','',pref.p);save()}
function theme(toggle=true){if(toggle)pref.light=!pref.light;document.body.classList.toggle('light',pref.light);$('theme').innerHTML=ico(pref.light?'moon':'sun')+(pref.light?'Dark':'Light')+' mode';if(toggle)save()}
let to
function toast(s){$('toast').textContent=s;$('toast').style.display='block';clearTimeout(to);to=setTimeout(()=>$('toast').style.display='none',5200)}
function dialog(html){$('modal').innerHTML=`<div class="stack">${html}</div>`;$('modal').showModal()}
function closeBox(){$('modal').close()}
function go(i){page=i;document.querySelector('.main').scrollTop=0;draw()}
const chosen=()=>items()[pref.choice]?.[0]||'Studio Pro'
function choose(i){
 if(i===14&&!pref.profile){go(2);return}
 pref.choice=i;pref.p=params(i);sync()
 if(page===1)go(0);else draw()
}
function savePreset(){
 dialog(`<h2>Save voice preset</h2><p>Keep these settings as a separate voice you can reuse.</p><input type="text" id="custom" maxlength="50" placeholder="My podcast voice"><div class="row"><button onclick="closeBox()">Cancel</button><button class="cta" onclick="addPreset()">Save preset</button></div>`)
}
function addPreset(){let s=$('custom').value.trim();if(!s)return;pref.custom.push([s,'Custom preset','mic','#71c9f9',{...pref.p}]);closeBox();choose(items().length-1)}
function tile(i){
 let [name,desc,icon,color]=items()[i]
 return `<button class="tile ${pref.choice===i?'active':''}" onclick="choose(${i})"><span class="glyph" style="color:${color}">${ico(icon)}</span><span><b>${esc(name)}</b><small>${esc(desc)}</small></span>${pref.choice===i?`<span class="check">${ico('check')}</span>`:''}</button>`
}
function slider([k,label,description,min=0,max=100,suffix='%']){
 let v=pref.p[k]
 return `<label title="${description}"><span class="between"><span>${label}</span><span class="val" id="v${k}">${v}${suffix}</span></span><input type="range" min="${min}" max="${max}" value="${v}" style="--pct:${100*(v-min)/(max-min)}%" oninput="adjust(this,'${k}','${suffix}')" onchange="save()"><small>${description}</small></label>`
}
function adjust(el,k,s){pref.p[k]=+el.value;el.style.setProperty('--pct',(100*(+el.value-el.min)/(el.max-el.min))+'%');$('v'+k).textContent=el.value+s;post('settings','',pref.p)}
function toggle(k,label){return `<label class="row"><input type="checkbox" ${pref.p[k]?'checked':''} onchange="pref.p['${k}']=+this.checked;sync()">${label}</label>`}
function mode(name){pref.mode=name;if(name==='Auto'){pref.p={...params(pref.choice),...pref.profile?.settings,auto:1}}sync();draw()}
const tabs=(list,sel,fn)=>`<div class="tabs">${list.map((s,i)=>`<button class="${sel===s?'active':''}" onclick="${fn}('${s}')">${s}</button>`).join('')}</div>`
function controls(){
 return `<div class="card panel"><div class="between wrap"><div><h2>Voice controls</h2><p>${esc(chosen())} · ${pref.mode==='Auto'?'Automatic levelling':pref.mode==='Simple'?'Fine-tune your sound':'Detailed processing'}</p></div>${tabs(['Auto','Simple','Expert'],pref.mode,'mode')}<div class="row"><button class="plain" onclick="choose(pref.choice)">Reset</button><button onclick="savePreset()">${ico('plus')} Save preset</button></div></div>
 ${pref.mode==='Auto'?`<div class="line between"><p>${pref.profile?'Using your saved room and voice measurements.':'Automatic gain is on. Measure your voice to personalise the settings.'}</p><button onclick="go(2)">Mic setup ${ico('arrow')}</button></div>`:`<div class="sliders">${(pref.mode==='Simple'?simple:expert).map(slider).join('')}</div>`}
 ${pref.mode==='Expert'?`<div class="line row wrap">${toggle('auto','Auto gain')}${toggle('click','Click repair')}<label>Hum filter <select onchange="pref.p.hum=+this.value;sync()">${[0,50,60].map(v=>`<option value="${v}" ${pref.p.hum===v?'selected':''}>${v?v+' Hz':'Off'}</option>`).join('')}</select></label></div><div class="bars" id="bands">${'<i></i>'.repeat(17)}</div><small>Live frequency levels · 65 Hz to 15 kHz</small>`:''}</div>`
}
function timer(t=0,f=true){let n=Math.floor(t);return [Math.floor(n/3600),Math.floor(n/60)%60,n%60].map(x=>String(x).padStart(2,'0')).join(':')+(f?`<span>.${String(Math.floor((t-n)*100)).padStart(2,'0')}</span>`:'')}
function connect(){post('connect',$('devices').value)}
function switchMic(){ready=false;m={};series=[];if(live.on)connect()}
function record(){post('record','',{preset:chosen(),params:pref.p,mic:live.mic})}
function routeTo(name){
 if(name==='Monitor'){dialog(`<h2>Headphones connected?</h2><p>Live monitoring plays your processed mic through the Mac’s current output. Use headphones at low volume to avoid feedback.</p><div class="row"><button onclick="closeBox()">Cancel</button><button class="cta" onclick="closeBox();post('route','Monitor')">Start monitoring</button></div>`)}
 else post('route',name)
}
function action(){
 if(live.rec)return `<button onclick="post('pause')">${ico(live.pause?'play':'pause')}${live.pause?'Resume':'Pause'}</button><button class="record" onclick="post('stop')"><span class="recDot stop"></span>Stop & save</button>`
 if(live.cal)return `<button onclick="post('cancel')">Cancel calibration</button>`
 if(!live.on)return `<button class="cta" onclick="connect()">${ico('mic')} Enable mic</button><button onclick="go(2)">${ico('spark')} Mic setup</button>`
 return `<button aria-label="Headphone monitoring" title="Headphone monitoring" class="${live.route==='Monitor'?'selected':''}" onclick="routeTo('${live.route==='Monitor'?'Off':'Monitor'}')">${ico('headphones')}</button><button class="record" id="rec" onclick="record()" ${ready?'':'disabled'}><span class="recDot"></span>Record</button><button title="Turn off microphone" onclick="post('off')">Mic off</button>`
}
function studio(){
 const quick=[...new Set([pref.choice,0,1,2,3])].slice(0,4).sort((a,b)=>a-b)
 return `<div class="grid"><section class="card hero"><div class="between"><div class="row"><i class="dot ${live.rec?'red':live.on?'':'dim'}"></i><span class="over">${live.rec?(live.pause?'Paused':'Recording'):live.cal?'Calibration':live.on?'Mic on':'Mic off'}</span></div><small>48 kHz &nbsp; · &nbsp; Mono &nbsp; · &nbsp; 32-bit float</small></div>
 <div class="timer" id="timer">${timer(live.seconds)}</div><div class="visual"><canvas id="wave"></canvas></div><div id="hint" class="hint">${live.on?'Speak to check your level.':'Enable your microphone to check your sound.'}</div>
 <div class="center">${action()}</div><div class="meter">INPUT<div class="rail"><div id="inputLevel"></div></div><b id="vol">– dB</b>OUT<div class="rail"><div id="outputLevel"></div></div><b id="out">– dB</b></div></section>
 <section class="card presets"><div class="between"><h2>Voice presets</h2><button class="plain" onclick="go(1)">View all ${ico('arrow')}</button></div>${quick.map(tile).join('')}</section></div>${controls()}`
}
function context(canvas){
 const w=canvas.clientWidth,h=canvas.clientHeight
 if(canvas.width!==w*2||canvas.height!==h*2){canvas.width=w*2;canvas.height=h*2}
 const c=canvas.getContext('2d');c.setTransform(2,0,0,2,0,0);c.clearRect(0,0,w,h);return [c,w,h]
}
function plot(){
 const el=$('wave');if(!el)return
 let [c,w,h]=context(el),g=c.createLinearGradient(0,0,w,0)
 g.addColorStop(0,'#3266ed00');g.addColorStop(.25,'#497dff');g.addColorStop(.55,'#73ccff');g.addColorStop(.8,'#9482ff');g.addColorStop(1,'#5989ff00')
 c.strokeStyle=g
 if(!ready){
  for(let j=0;j<26;j++){
   c.beginPath();c.globalAlpha=.18+j*.012;c.lineWidth=.8
   for(let x=0;x<w;x+=1.5){let t=x/w,y=Math.sin(t*18+j*.085)*Math.sin(t*6.2-.9+j*.028)*Math.pow(Math.sin(t*Math.PI),1.8)
    c.lineTo(x,h*(.5+.44*y))}
   c.stroke()
  }
 }else{
  c.lineCap='round';c.lineWidth=2.5
  const n=Math.floor(w/4)
  for(let i=0;i<n;i++){
   let d=series[series.length-n+i]||0
   c.beginPath();c.moveTo(i*4,h*.5-Math.max(.5,h*d*.48));c.lineTo(i*4,h*.5+Math.max(.5,h*d*.48));c.stroke()
  }
 }
}


function setup(){
 let p=pref.profile
 return `<div class="grid"><section class="card stack"><div class="between"><h2>${live.cal?'Calibrating…':'Your voice check'}</h2><span class="badge">18 seconds</span></div>
 <p>Point the speaking end of your Kreo toward you, about a handspan away. Leave the room as you normally record in it.</p>
 <h3 id="coach">${live.cal?'Stay quiet for 3 seconds.':'1. Stay quiet for the first 3 seconds.'}</h3><div class="rail" style="flex:none"><div id="progress"></div></div>
 <h3>2. Read this in your usual voice.</h3><p style="font-size:17px;color:var(--ink)">“Today I’m testing my microphone. I want every word to sound clear, whether I’m explaining a new idea, recording a video or talking with a client. This is how I normally speak.”</p>
 <p>Keep talking until the test ends. Only measurements are saved.</p>
 <div class="row">${live.cal?'<button onclick="post(\'cancel\')">Cancel</button>':!live.on?'<button class="cta" onclick="connect()">Enable mic</button>':`<button class="cta" onclick="post('calibrate')">${ico('spark')} Start calibration</button><button onclick="post('off')">Mic off</button>`}</div></section>
 <section class="card stack"><h2>Signal check</h2><div class="num" id="level">— dB</div><small id="guide">Speak into the microphone.</small><div class="bars" id="bands">${'<i></i>'.repeat(17)}</div><div><small>On-device sound detection</small><h3 id="sound">Waiting for an input…</h3></div><div class="line"><h3>Voice Isolation</h3><p>For steady fan noise, try Apple’s speech isolation when available. Mic modes can also affect the original take.</p></div><button onclick="post('isolation')" id="iso">${dev.isolation?'Isolation on':'Open mic modes'}</button></section></div>
 ${p?`<div class="card panel"><div class="between"><h2>My Signature Voice</h2><button class="cta" onclick="choose(14);go(0)">Use my profile</button></div><div class="row wrap mt">${[['Estimated score',p.score+'/100'],['Room noise',p.noise+' dB'],['Speech level',p.voice+' dB'],['Voice peak',p.peak+' dB'],['Level decay',p.samples?p.tail+' dB':'Unknown']].map(([k,v])=>`<div class="grow"><small>${k}</small><h2>${v}</h2></div>`).join('')}</div><p class="line">${p.peak>=-1?'Lower the gain on the mic and retry.':p.peak< -25?'Move a little closer and try again.':'Your peak level looks usable.'} The score estimates speech level and separation from noise. Decay approximates how quickly sound drops after words.</p></div>`:''}`
}
function virtual(){
 let on=['Virtual','BlackHole'].includes(live.route),name=live.route==='BlackHole'?'BlackHole 2ch':'Vocal Studio Mic'
 return `<section class="card stack"><div class="between"><h2>${name}</h2><span class="badge">${on?'Routing on':'Routing off'}</span></div>
 <div class="three">${[[live.mic||'Your microphone','mic','1. Enable the mic to check its signal.'],[chosen(),'wave','2. Pick your voice preset in Studio.'],[name,'send','3. Select this input in Zoom, Meet or OBS.']].map(([title,i,t])=>`<div class="card stack"><div class="glyph blue">${ico(i)}</div><h3>${esc(title)}</h3><p>${t}</p></div>`).join('')}</div>
 <p>Keep Vocal Studio open during the call. The virtual input uses a macOS audio tap limited to this app. Allow audio capture if prompted. Your usual speakers stay selected. Check the input meter in the receiving app before you go live.</p>
 <div class="row">${on?`<button class="cta" onclick="routeTo('Off')">Stop routing</button>`:!live.on?'<button class="cta" onclick="connect()">Enable mic</button>':`<button class="cta" onclick="routeTo('Virtual')">${ico('send')} Start virtual mic</button>`}<button onclick="go(0)">Back to studio</button></div>
 ${on?`<div class="line between"><div><h3>Test the virtual input</h3><p id="returnStatus">Speak while the test reads the virtual device for 8 seconds.</p></div><button onclick="runCheck()">Check signal</button></div>`:''}
 <small>Playback and headphone monitoring are unavailable while routing. Pausing a recording does not mute the virtual mic.</small></section>
 <section class="card panel"><h2>Alternative route with BlackHole</h2><p>If your calling app can’t see Vocal Studio Mic, install BlackHole 2ch, start the route below and select BlackHole 2ch as the calling app’s input. Keep your system output on headphones or speakers.</p><div class="row mt"><button onclick="post('help')">Get BlackHole 2ch</button><button onclick="routeTo('BlackHole')" ${!live.on||on?'disabled':''}>Route to BlackHole</button></div></section>`
}
function settings(){
 return `<div class="stack"><section class="card stack"><h2>Recording preferences</h2><div class="between"><div><h3>Local takes</h3><p>Music / Vocal Studio · 48 kHz mono · Two 32-bit float WAV files per take</p></div><button onclick="post('folder')">Open folder</button></div>
 <div class="between line"><div><h3>Microphone permission</h3><p>Allow Vocal Studio in macOS Privacy & Security to start capturing audio.</p></div><button onclick="post('privacy')">System Settings</button></div>
 <div class="between line"><div><h3>Apple Voice Isolation</h3><p>Availability depends on the input device and macOS. Enable your mic first.</p></div><button onclick="post('isolation')">Mic modes</button></div>
 <div class="between line"><div><h3>Export engine</h3><p>${dev.ff?'FFmpeg is available for local exports and mastering.':'Install FFmpeg using Homebrew for editor previews, import and export.'}</p></div><button onclick="post('refresh')">Refresh</button></div></section>
 <section class="card"><h2>Keyboard shortcuts</h2>${[['Start / stop recording in Studio','R'],['Pause / resume recording or playback','Space'],['Studio through Settings','⌘ 1–7'],['Undo / redo cuts','⌘ Z / ⇧ ⌘ Z']].map(([a,b])=>`<div class="line between">${a}<kbd>${b}</kbd></div>`).join('')}</section></div>`
}
function list(){
 return `<div class="between"><h2>${takes.length} saved ${takes.length===1?'take':'takes'}</h2><div class="row"><button onclick="post('folder')">${ico('folder')} Open folder</button><button class="cta" onclick="post('import',chosen(),{params:pref.p})">${ico('plus')} Import audio</button></div></div>
 <div class="stack mt">${takes.length?takes.map((t,i)=>`<div class="card between"><div class="glyph blue">${ico('wave')}</div><div class="grow name"><h3 class="name">${esc(t.name||t.id)}</h3><p>${esc(t.preset)} · ${esc(t.mic||'Imported')} ${t.recovered?' · Recovered':''}</p></div><small>${timer(t.duration,false)}</small><button onclick="post('select',takes[${i}].id)">Edit take ${ico('arrow')}</button></div>`).join(''):`<div class="card empty"><div class="glyph">${ico('mic')}</div><h2>Your first take starts here</h2><p>Record in Studio or import audio to compare presets and edit.</p><button onclick="go(0)">Open Studio</button></div>`}</div>`
}
function draw(){
 $('nav').innerHTML=navs.map(([i,n],a)=>`<button class="nav ${page===a?'active':''}" onclick="go(${a})">${ico(i)}${n}${a===5&&['Virtual','BlackHole'].includes(live.route)?'<span class="dot"></span>':''}</button>`).join('')
 $('title').textContent=navs[page][2];$('subtitle').textContent=navs[page][3]
 $('strip').innerHTML=page!==0&&live.rec?`<div class="notice between"><span>● ${live.pause?'Recording paused':'Recording in progress'}</span><button onclick="go(0)">Show recorder</button></div>`:live.route!=='Off'?`<div class="notice between"><span>${live.route==='Monitor'?'Headphone monitoring':live.route==='Virtual'?'Vocal Studio Mic':'BlackHole 2ch'} is on</span><button onclick="routeTo('Off')">Turn off</button></div>`:''
 $('page').innerHTML=[studio,()=>`<div class="three">${items().map((_,i)=>tile(i)).join('')}</div><button class="mt" onclick="savePreset()">${ico('plus')} Save current settings</button>`,setup,list,editor,virtual,settings][page]()
 plot();if(page===4)timeline()
}
function updateMeter(v){
 m=v
 if(!ready){ready=true;if($('rec'))$('rec').disabled=false}
 series.push(Math.min(1,Math.max(0,(v.out+63)/61)**1.65));if(series.length>420)series.shift()
 if(v.in> -1){tip='Too loud. Lower gain on the mic to avoid distortion.';lastTip=Date.now()+1800}
 else if(Date.now()>lastTip) {
  tip=v.in< -65?'Waiting for your voice. Check mute if the meter stays flat.':v.in< -31?'Quiet signal. Try moving a little closer.':v.floor> -34&&series.length>100?'Steady sound detected. Try Voice Isolation for fan noise.':'Good level. Keep this distance.'
  lastTip=Date.now()+600
 }
 if($('timer')){
  $('timer').innerHTML=timer(live.cal?v.cal:v.elapsed)
  $('hint').textContent=live.cal?(v.cal<3?'Stay quiet…':'Keep speaking…'):tip
  for(const [bar,txt,x] of [['inputLevel','vol',v.in],['outputLevel','out',v.out]]){
   $(bar).style.clipPath=`inset(0 ${Math.max(0,Math.min(100,-x*100/60))}% 0 0)`;$(txt).textContent=(x< -99?'–':Math.round(x))+' dB'
  }
  plot()
 }
 if($('bands'))Array.from($('bands').children).forEach((b,i)=>b.style.height=v.bands[i]*100+'%')
 if($('level')){
  $('level').textContent=Math.round(v.in)+' dB';$('guide').textContent=tip
  if(live.cal){$('progress').style.clipPath=`inset(0 ${100-v.cal*100/18}% 0 0)`;$('coach').textContent=(v.cal<3?'Stay quiet for ':'Speak naturally for ')+Math.ceil((v.cal<3?3:18)-v.cal)+'s'}
 }
}


let ed={},undo=[],redo=[],tr={},a=0,b=0,play={},savedID='',orig=[],gains=[],offsets=[]
function editSave(){post('edit','',ed)}
function change(next){
 if(!next.length||!next.some(([l,r])=>r-l>.01)){toast('Keep some audio in the take.');return}
 undo.push(ed.segments);redo=[];ed.segments=next;editSave();draw()
}
function revise(from,to){if(from.length){to.push(ed.segments);ed.segments=from.pop();editSave();draw()}}
function cut(type){
 let next=[]
 for(let [l,r] of ed.segments){
  if(type==='keep')next.push([Math.max(a,l),Math.min(b,r)])
  if(type==='cut')next.push([l,Math.min(a,r)],[Math.max(b,l),r])
  if(type==='split')next.push([l,Math.min(a,r)],[Math.max(a,l),r])
 }
 change(next.filter(([l,r])=>r-l>.01))
}
function timeline(){
 const el=$('timeline');if(!el||!selected)return
 let [ctx,w,h]=context(el),d=selected.duration||1
 ctx.fillStyle='#4a83ff21';for(let [l,r] of ed.segments)ctx.fillRect(w*l/d,0,w*(r-l)/d,h)
 ctx.fillStyle='#648eff2b';ctx.fillRect(w*a/d,0,w*(b-a)/d,h)
 wave.forEach((v,i)=>{let t=i*d/wave.length;ctx.fillStyle=ed.segments.some(([l,r])=>l<=t&&r>=t)?'#679dff':'#81899d65';ctx.fillRect(w*i/wave.length,h*(.5-v*.47),Math.max(1,w/wave.length-.65),Math.max(1,v*h*.94))})
 ctx.fillStyle='#8ad7fa';for(let p of [a,b])ctx.fillRect(w*p/d-1,0,2,h)
 ctx.fillStyle='#ffac58';for(let [l] of ed.segments.slice(1))ctx.fillRect(w*l/d-1,0,2,h)
}
function selectRange(e){
 let x=Math.max(0,Math.min(1,e.offsetX/e.currentTarget.clientWidth))*selected.duration
 if(e.type==='pointerdown'){e.currentTarget.setPointerCapture(e.pointerId);a=x;b=x;pending=x}
 else if(pending!==false){a=Math.min(pending,x);b=Math.max(pending,x);if(e.type==='pointerup')pending=false}
 else return
 $('start').value=a.toFixed(2);$('end').value=b.toFixed(2);timeline()
}
function rangeEdit(){let max=selected.duration;a=Math.max(0,Math.min(max,+$('start').value));b=Math.max(a,Math.min(max,+$('end').value));timeline()}
function renderTake(cmd,source=ed.source,compare=false){
 let extra={source,params:pref.p,gains,offsets}
 post(cmd,'',{...ed,...extra,...(compare?{master:true,compare:true}:{})})
}
function setSource(s){ed.source=s;editSave();draw()}
const tick=(k,t)=>`<label class="row"><input type="checkbox" ${ed[k]?'checked':''} onchange="ed.${k}=this.checked;editSave()">${t}</label>`
function editor(){
 if(!selected)return `<div class="card empty"><div class="glyph">${ico('edit')}</div><h2>Choose a take to edit</h2><p>Record or import a voice track to begin.</p><button class="cta" onclick="go(3)">Browse recordings</button></div>`
 let d=selected.duration
 return `<div class="stack"><section class="card stack">
 <div class="between"><div class="name"><h2 class="name">${esc(selected.name||selected.id)}</h2><p>${esc(selected.preset)} · ${d.toFixed(2)} seconds · ${ed.segments.length} clip(s)</p></div><div class="row"><button onclick="post('reveal')">Show files</button><button title="Undo edit" onclick="revise(undo,redo)" ${undo.length?'':'disabled'}>${ico('undo')}</button><button title="Redo edit" onclick="revise(redo,undo)" ${redo.length?'':'disabled'}>${ico('redo')}</button></div></div>
 <canvas id="timeline" onpointerdown="selectRange(event)" onpointermove="selectRange(event)" onpointerup="selectRange(event)"></canvas>
 <div class="between wrap"><div class="row"><label>From <input type="number" step=".01" id="start" value="${a.toFixed(2)}" onchange="rangeEdit()"></label><label>to <input type="number" step=".01" id="end" value="${b.toFixed(2)}" onchange="rangeEdit()"> s</label></div><div class="row wrap"><button onclick="cut('keep')">Keep range</button><button onclick="cut('cut')">Cut range</button><button onclick="cut('split')">Split at start</button><button onclick="change([[0,selected.duration]])">Restore</button></div></div>
 <small>Drag across the waveform to select a range. Dimmed sections are excluded. Click a clip below to select it.</small>
 <div class="row wrap">${ed.segments.map(([x,y],i)=>`<button onclick="a=${x};b=${y};draw()">${i+1} · ${x.toFixed(1)} – ${y.toFixed(1)}s</button>`).join('')}</div>
 <div class="between line wrap"><h3>Voice track</h3>${tabs(['Original','Studio','Current'],ed.source,'setSource')}<button onclick="go(1)">Change preset</button></div>
 <small>Original is the mic capture. Studio is the recorded effect. Current applies ${esc(chosen())} and your latest controls to the original.</small>
 <div class="row wrap"><button onclick="post('direct','Original')">Hear original</button><button onclick="post('direct','Studio')">Hear studio</button><button onclick="renderTake('preview','Original',true)">Matched A · Original</button><button onclick="renderTake('preview',ed.source==='Original'?'Studio':ed.source,true)">Matched B · Enhanced</button></div>
 <div class="row"><button class="cta" onclick="renderTake('preview')">${ico('play')} Preview mix</button><button id="pauseplay" onclick="post('playpause')">${ico(play.playing?'pause':'play')}</button><input aria-label="Seek" id="seek" type="range" style="margin:0;--pct:0%" min="0" max="1000" value="0" oninput="window.webkit.messageHandlers.studio.postMessage({cmd:'seek',seconds:this.value*play.duration/1000})"><small id="pos">00:00:00</small></div></section>
 <div class="two" style="gap:16px"><section class="card stack"><h2>Cleanup & mix</h2>${tick('clean','Reduce background noise and clicks')}${tick('short','Shorten pauses over 0.65 seconds')}${tick('fade','Fade in and out')}${tick('duck','Lower backing tracks under speech')}
 ${tracks.map((t,i)=>`<div class="line"><div class="between"><b class="name">${esc(t)}</b><button onclick="gains.splice(${i},1);offsets.splice(${i},1);post('remove','${i}')">Remove</button></div><div class="row wrap mt"><label>Gain <input type="number" min="-60" max="6" value="${gains[i]}" onchange="gains[${i}]=+this.value"> dB</label><label>Start <input type="number" min="0" value="${offsets[i]}" onchange="offsets[${i}]=+this.value"> s</label></div></div>`).join('')}
 <button onclick="post('track')">${ico('plus')} Add backing track</button><small>Backing tracks are linked for this editing session only.</small></section>
 <section class="card stack"><h2>Export a copy</h2>${tick('master','Master loudness automatically')}
 <label>Listening target<select class="wide mt" onchange="ed.target=this.selectedIndex;ed.lufs=+this.value;editSave()">${[['Podcast · −16 LUFS',-16],['YouTube · −14 LUFS',-14],['Instagram · −14 LUFS',-14],['Voiceover · −18 LUFS',-18],['Course · −16 LUFS',-16]].map(([s,v],i)=>`<option value="${v}" ${i===ed.target?'selected':''}>${s}</option>`).join('')}</select></label>
 <label>File type<select class="wide mt" onchange="ed.codec=this.value;editSave()">${Object.entries({wav:'WAV · 24-bit',float:'WAV · 32-bit float',mp3:'MP3 · 320 kbps',m4a:'M4A · AAC',flac:'FLAC · lossless'}).map(([k,v])=>`<option value="${k}" ${ed.codec===k?'selected':''}>${v}</option>`).join('')}</select></label>
 <button class="cta" onclick="renderTake('export')">${ico('save')} Export audio</button></section></div>
 <section class="card stack"><div class="between wrap"><h2>On-device transcript</h2><div class="row"><select id="lang"><option value="en-IN">English (India)</option><option value="en-US">English (US)</option><option value="hi-IN">Hindi</option></select><button onclick="post('transcribe',$('lang').value)">Transcribe</button></div></div>
 <p>Uses the full Studio take and installed Apple speech languages. Filler detection depends on which words Apple returns.</p><div class="text" id="speech">${esc(tr.text)}</div><small id="fills">${esc(tr.fillers?.join(' · '))}</small></section></div>`
}
let returnPeak=-120
function runCheck(){returnPeak=-120;$('returnStatus').textContent='Checking the virtual signal. Speak now…';post('returnTest')}
function receive(kind,d){
 switch(kind){
 case 'prefs':
  Object.assign(pref,d);if(!pref.p)pref.p=params(pref.choice)
  theme(false);post('settings','',pref.p);draw();break
 case 'devices':{
  const sel=$('devices'),id=live.id||sel.value
  if(JSON.stringify(dev.devices)!==JSON.stringify(d.devices)){
    sel.innerHTML=d.devices.map(x=>`<option value="${esc(x.id)}">${esc(x.name)}</option>`).join('')||'<option value="">Check mic access</option>'
    if(d.devices.some(x=>x.id===id))sel.value=id
  }
  dev=d;$('space').textContent=(d.free/1e9).toFixed(1)+' GB free · '+Math.floor(d.free/1382400000)+'h est.'
  if($('iso'))$('iso').textContent=d.isolation?'Isolation on':'Open mic modes'
  break}
 case 'live':
  if(!d.on||d.id!==live.id){ready=false;series=[];m={}}
  live=d;$('devices').disabled=d.rec||d.cal;$('linkdot').className='dot'+(live.on?'':' dim')
  if(d.id)$('devices').value=d.id
  draw();break
 case 'meter':updateMeter(d);break
 case 'sound':if(live.on && $('sound'))$('sound').textContent=d.label==='Unavailable'?d.label:d.confidence<0.28?'Mixed sounds':d.label+' · '+Math.round(d.confidence*100)+'% confidence';break
 case 'returnMeter':returnPeak=Math.max(returnPeak,d.peak);if($('returnStatus'))$('returnStatus').textContent='Checking… '+Math.round(d.peak)+' dB. Keep speaking.';break
 case 'checkDone':if($('returnStatus'))$('returnStatus').textContent=returnPeak > -65?'Signal detected at virtual input · peak '+Math.round(returnPeak)+' dB':'No clear signal. Check audio capture access or try BlackHole 2ch.';break
 case 'profile':
  for(let k in d.settings)d.settings[k]=Math.round(d.settings[k])
  pref.profile=d;pref.choice=14;pref.p=params(14);sync();draw();toast('My Signature Voice is saved and active.');break
 case 'saved':savedID=d.id;post('refresh');toast('Take saved. Open Recordings to compare both versions.');break
 case 'takes':takes=d.items;if(page===3)draw();break
 case 'selection':
  selected=takes.find(t=>t.id===d.id);if(!selected)return
  a=0;b=selected.duration;wave=d.wave;tr=d.transcript
  ed={segments:[[a,b]],duck:true,master:true,lufs:-16,target:0,codec:'wav',source:'Studio',...d.edit}
  undo=[];redo=[];tracks=[];gains=[];offsets=[];go(4);break
 case 'tracks':tracks=d.names;tracks.forEach((_,i)=>{gains[i]??=-20;offsets[i]??=0});draw();break
 case 'playback':
  play=d;if($('seek')){
   $('seek').value=d.duration?d.position*1000/d.duration:0;$('seek').style.setProperty('--pct',+$('seek').value/10+'%')
   $('pos').textContent=timer(d.position,false);$('pauseplay').innerHTML=ico(d.playing?'pause':'play')
  }break
 case 'transcript':tr=d;if($('speech')){$('speech').textContent=d.text;$('fills').textContent=d.fillers?.join(' · ')||''}break
 case 'busy':$('doing').textContent=d.text||'';$('busy').hidden=!d.text;break
 case 'error':case 'notice':toast(d.text);break
 }
}
window.receive=receive
window.addEventListener('resize',()=>{plot();timeline()})
window.addEventListener('keydown',e=>{
 if(e.repeat||$('modal').open||!$('busy').hidden||/INPUT|SELECT/.test(e.target.tagName))return
 if(e.metaKey&&/^[1-7]$/.test(e.key)){go(+e.key-1);return}
 if(e.metaKey&&e.key.toLowerCase()==='z'&&page===4){e.preventDefault();e.shiftKey?revise(redo,undo):revise(undo,redo);return}
 if(e.metaKey||e.altKey||e.ctrlKey)return
 if(e.code==='KeyR'&&page===0){live.rec?post('stop'):ready?record():connect()}
 if(e.code==='Space'&&(live.rec||page===4)){e.preventDefault();post(live.rec?'pause':'playpause')}
})
$('logo').innerHTML=ico('wave');$('micicon').innerHTML=ico('mic')
pref.p=params(0);theme(false);draw();post('init')

