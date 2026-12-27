const fs=require('fs'),vm=require('vm'),assert=require('node:assert');
const sent=[],nodes={}
const canvas=new Proxy({},{get:()=>()=>canvas})
const node=id=>nodes[id]??={id,scrollTo(){},classList:{toggle(){}},style:{setProperty(){}},children:[],getContext:()=>canvas,clientWidth:500,clientHeight:130,showModal(){},close(){}}
const ctx={document:{body:node('body'),getElementById:node,querySelector:node},window:{webkit:{messageHandlers:{studio:{postMessage:d=>sent.push(d)}}},addEventListener(){}},setTimeout:()=>0,clearTimeout(){},assert}
vm.createContext(ctx)
vm.runInContext(fs.readFileSync(__dirname+'/../UI/studio.js','utf8'),ctx)
vm.runInContext(`
receive('prefs',{})
receive('devices',{devices:[{name:'KREO KAST',id:'kreo'}],free:1000000000})
receive('live',{on:true,route:'Off',id:'kreo',mic:'KREO KAST',rec:false})
receive('meter',{in:-12,out:-8,rms:-16,floor:-50,bands:Array(17).fill(.4),elapsed:0})
assert.equal(ready,true)
for(let x=0;x<7;x++)go(x)
for(let x=0;x<14;x++)choose(x)
receive('profile',{settings:{trim:6,noise:35,gate:-50,room:28,clarity:67},score:90})
assert.equal(pref.choice,14)
go(0);mode('Auto');mode('Expert');mode('Simple')
record()
receive('takes',{items:[{id:'abc',duration:10,preset:'Studio Pro'}]})
receive('selection',{id:'abc',wave:[0.1,0.3],transcript:{},edit:{}})
a=3;b=5;cut('cut');assert.equal(JSON.stringify(ed.segments),'[[0,3],[5,10]]')
revise(undo,redo);assert.equal(ed.segments.length,1)
revise(redo,undo);assert.equal(ed.segments.length,2)
receive('tracks',{names:['one','two']});renderTake('preview','Current')
`,ctx)
assert(sent.find(m=>m.cmd==='record').opts.mic==='KREO KAST')
assert(sent.at(-1).opts.gains.length===2)
console.log('UI logic passed with simulated device, all screens, calibration, presets, A/B and cuts')
