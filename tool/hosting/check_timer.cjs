// Exercise the exact legacy Web timer bridge without writing a workout.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const vm = require('node:vm');
const source = fs.readFileSync(process.argv[2], 'utf8');
const review = source.slice(source.indexOf('function reviewExercise('), source.indexOf('function copyProperties('));
const methods = source.slice(source.indexOf('rh(){return reviewExercise('), source.indexOf('vm(){var s=0,r=A.A(t.H)', source.indexOf('rh(){return reviewExercise(')));
assert.ok(review.length > 0 && methods.length < 5000);
const hour = 3600000, start = Date.UTC(2026, 11, 30, 0);
const now = { value: start };
const input = {}, save = {disabled: true}, form = {}, cancel = {};
let opened = false;
const dialog = {
  setAttribute(){}, querySelector(s){return {input, form, '[type=submit]': save, '[type=button]': cancel}[s]},
  showModal(){opened = true}, close(){opened = false; this.onclose()}, remove(){}
};
const document = {createElement:()=>dialog,body:{appendChild(){}}};
class Instant {
  constructor(ms){ this.a=ms }
  ec(other){ return {a:(this.a-other.a)*1000} }
}
let result;
const chain = {gfq(){return this},e3(){return this},en(){return this},a:{c8(data){result=data}}};
const A = {
  A(){},w:f=>f,z:f=>f(0),D(){}, aA4:class {},aA:Instant,
  ht:()=>({hw:o=>o.a}), bI:(a,b,c,d,m)=>({a:m*60000000}),
  bA(){},jc:()=>({gf8:()=>({a:{c:{a:{a:'demo'}}}})}),c7:class {}, lB:()=>chain,l3:()=>chain,
  b_r:v=>v,ai:fields=>Object.fromEntries(Array.from({length:fields.length/2},(_,i)=>fields.slice(2*i,2*i+2))),
};
const timer = vm.runInNewContext(review+'\n({'+methods+'})',{document,Date:{now:()=>now.value},A,t:{},$:{b9:{di(){}},dr(){}}});
const stop = ms=>{
  result=undefined;
  Object.assign(timer,{w:true,c:{},d:new Instant(start),as:'example',y:30,ai(){},ag0:d=>d.a/1000000});
  now.value=start+ms;
  timer.rh();
};
stop(4*hour-1000);
assert.deepEqual({...result},{end_time:now.value,duration:14399,is_goal_achieved:true});
for(const ms of [4*hour,4*hour+1000,25*hour]){
  stop(ms);
  assert.ok(opened && result===undefined);
  cancel.onclick();
  assert.ok(!opened && result===undefined);
  timer.rh();
  for(const value of ['', '0','-5','1.5',ms>=24*hour?'1440':'241']){
    input.value=value;input.oninput();assert.ok(save.disabled);
  }
  input.value='22';input.oninput();form.onsubmit({preventDefault(){}});
  assert.deepEqual({...result},{duration_reviewed:true,end_time:start+22*60000,duration:1320,is_goal_achieved:false});
}
console.log('Browser timer: 03:59:59, 04:00:00, 04:00:01, 25h, cancel and corrected saves passed.');
