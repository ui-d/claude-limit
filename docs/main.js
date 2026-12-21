
const $=id=>document.getElementById(id);
$('toggle').onclick=()=>{let open=$('panel').hidden;$('panel').hidden=!open;$('toggle').setAttribute('aria-expanded',open);$('hint').hidden=open};
const samples=[[27,69,52,14,7],[78,84,66,33,24],[94,89,80,54,49]];
let index=0;
['Session (5h)','Weekly · All models','Weekly · Fable','Session (5h)','Weekly · All models'].forEach((label,i)=>{
$(i<3?'claudeRows':'gptRows').insertAdjacentHTML('beforeend','<div class="meter"><div class="row">'+label+'<b></b></div><div class="track"><div></div></div><small>Resets in '+['2h 17m','3d 5h','3d 5h','4h 03m','6d 8h'][i]+'</small></div>')});
function render(){const data=samples[index];$('values').innerHTML='5h '+data[0]+' · 7d '+data[1]+'<span class="model"> · Fable '+data[2]+'</span> | G '+data[3]+' · '+data[4];
document.querySelectorAll('.meter').forEach((el,i)=>{const level=data[i],bar=el.querySelector('.track div');el.querySelector('b').textContent=level+'%';bar.style.width=level+'%';bar.style.background=level>=90?'#ce4035':level>=75?'#da7815':''})}
render();$('refreshDemo').onclick=()=>{index=(index+1)%samples.length;render()};
const tabs=document.querySelectorAll('.tabs button');tabs.forEach((b,i)=>b.onclick=()=>{tabs.forEach(t=>t.setAttribute('aria-pressed',t===b));$('meaning').textContent=['You’ve used 27% of your five-hour Claude session.','You’ve used 69% of your weekly Claude allowance across all models.','You’ve used 52% of the weekly limit for this particular Claude model.','You’ve used 14% of your ChatGPT session and 7% of your weekly limit.','You’ve used 1% of your ChatGPT weekly allowance on a plan with no session limit.'][i]});tabs[0].click();
$('copy').onclick=async()=>{const label=$('copy').querySelector('span');try{await navigator.clipboard.writeText($('commands').textContent);label.textContent='Copied'}catch{const range=document.createRange();range.selectNodeContents($('commands'));getSelection().removeAllRanges();getSelection().addRange(range);label.textContent='Press ⌘C'}setTimeout(()=>label.textContent=guided?'Copy step':'Copy commands',2500)}

const root=document.documentElement;
function syncTheme(){
  const night=root.dataset.theme==='night';
  $('theme').querySelector('use').setAttribute('href',night?'#sun':'#moon');
  $('theme').title=night?'Switch to day mode':'Switch to night mode';
  $('theme').setAttribute('aria-label',$('theme').title);
}
syncTheme();
$('theme').onclick=()=>{
  root.dataset.theme=root.dataset.theme==='night'?'day':'night';
  try{localStorage.setItem('miarka-theme',root.dataset.theme)}catch{}
  syncTheme();
};
function menu(open){
  $('nav').classList.toggle('open',open);
  $('hamburger').setAttribute('aria-expanded',open);
}
$('hamburger').onclick=()=>menu(!$('nav').classList.contains('open'));
document.addEventListener('click',e=>{if(!e.target.closest('#hamburger'))menu(false)});
document.addEventListener('keydown',e=>{
  if(e.key==='Escape'&&$('nav').classList.contains('open')){menu(false);$('hamburger').focus()}
});
const choices=[[8,4],[78,32],[96,83]];
const presets=[...document.querySelectorAll('.presets button')];
const names=['Claude','ChatGPT'];
const dials=names.map((name,i)=>{
  const div=document.createElement('div');
  div.className='gaugeRow';
  div.innerHTML=`<div class="dial"><svg viewBox="0 0 128 104" aria-hidden="true">
  <path d="M17 92 A54 54 0 1 1 111 92"/>
  <path class="fill" pathLength="100" d="M17 92 A54 54 0 1 1 111 92"/>
  <path class="divisions" d="M28 85 A42 42 0 1 1 100 85" pathLength="201" stroke-dasharray="1 9"/>
  <text x="64" y="72" text-anchor="middle"></text><text class="sub" x="64" y="90" text-anchor="middle">used</text></svg></div>
  <div><label for="slider${i}"><svg><use href="${i?'#gpt':'#claude'}"/></svg>${name}<span></span></label>
  <input id="slider${i}" aria-label="${name} session usage" type="range" min="0" max="100">
  <div class="scale" aria-hidden="true"><span>0%</span><span>75%</span><span>90%</span></div></div>`;
  $('gauges').append(div);
  const control=div.querySelector('input');
  control.oninput=update;
  return {div,control};
});
function update(){
  const levels=dials.map(({div,control})=>{
    const n=Number(control.value);
    div.style.setProperty('--level',n>=90?'var(--danger)':n>=75?'var(--warning)':'var(--accent)');
    div.style.setProperty('--value',n+'%');
    const fill=div.querySelector('.fill');
    fill.setAttribute('stroke-dasharray',n+' 101');
    fill.style.opacity=n?1:0;
    div.querySelector('text').textContent=n+'%';
    div.querySelector('label span').textContent=(100-n)+'% left';
    control.setAttribute('aria-valuetext',n+'% used, '+(100-n)+'% remaining');
    return n;
  });
  const hi=levels[0]>=levels[1]?0:1,lo=1-hi;
  const most=levels[hi],least=levels[lo];
  let msg;
  if(least===100)msg='Both sessions are at their limits. Check the reset times before starting another task.';
  else if(least>=90)msg='Both sessions are in the red. Check the reset times before starting a long task.';
  else if(most===100)msg=names[hi]+' is at its session limit. '+names[lo]+' has '+(100-least)+'% left.';
  else if(least>=75)msg='Both sessions are at or above the 75% warning threshold. '+(most===least?'They have the same percentage left.':names[lo]+' has '+(100-least)+'% of its session left.');
  else if(most>=75)msg=names[hi]+' has '+(100-most)+'% of its session left. '+names[lo]+' still has '+(100-least)+'% available.';
  else msg='Both sessions are below the 75% warning. Claude has '+(100-levels[0])+'% left and ChatGPT has '+(100-levels[1])+'% left.';
  $('feedback').textContent=msg;
  presets.forEach((b,i)=>b.setAttribute('aria-pressed',choices[i].every((v,k)=>v===levels[k])));
}
function choose(i){dials.forEach(({control},j)=>control.value=choices[i][j]);update()}
presets.forEach((b,i)=>b.onclick=()=>choose(i));
$('restart').onclick=()=>choose(1);
choose(1);
const full=$('commands').textContent;
const lines=full.split('\n');
const commands=[lines.slice(0,2).join('\n'),...lines.slice(2)];
const titles=['Clone the repository and enter its folder.','Build the app with Swift.','Copy Miarka into Applications.','Open Miarka and check your menu bar.'];
let guided=false,step=0;
const modes=[...document.querySelectorAll('.installTabs button')];
function displayStep(){
  modes.forEach((b,i)=>b.setAttribute('aria-pressed',i===Number(guided)));
  $('steps').hidden=$('instruction').hidden=!guided;
  $('instruction').textContent=titles[step];
  $('commands').textContent=guided?commands[step]:full;
  $('copy').querySelector('span').textContent=guided?'Copy step':'Copy commands';
  $('count').textContent=(step+1)+' of '+commands.length;
  $('next').textContent=step===commands.length-1?'Show all':'Next step';
  $('prev').disabled=step===0;
}
modes.forEach((b,i)=>b.onclick=()=>{guided=!!i;step=0;displayStep()});
$('prev').onclick=()=>{if(step>0)step--;displayStep()};
$('next').onclick=()=>{if(step<commands.length-1)step++;else{guided=false;step=0}displayStep()};
const answers=[...document.querySelectorAll('#faq details')];
function allOpen(){return answers.every(d=>d.open)}
$('expand').onclick=()=>{const show=!allOpen();answers.forEach(d=>d.open=show)};
answers.forEach(d=>d.ontoggle=()=>{$('expand').textContent=allOpen()?'Collapse all':'Expand all'});
