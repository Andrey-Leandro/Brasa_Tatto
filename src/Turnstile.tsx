import {useEffect,useRef,useState} from 'react';
type Widget={render:(el:HTMLElement,options:Record<string,unknown>)=>string;remove:(id:string)=>void};
let script:Promise<Widget>|undefined;
function loadWidget(){
 const w=window as Window&{turnstile?:Widget};if(w.turnstile)return Promise.resolve(w.turnstile);
 if(!script)script=new Promise<Widget>((resolve,reject)=>{
  const tag=document.createElement('script');tag.src='https://challenges.cloudflare.com/turnstile/v0/api.js?render=explicit';tag.async=true;
  const timer=window.setTimeout(()=>{tag.remove();reject(Error('Tempo de verificação excedido.'))},15000);
  tag.onload=()=>{clearTimeout(timer);if(w.turnstile)resolve(w.turnstile);else{tag.remove();reject(Error('Verificação indisponível.'))}};
  tag.onerror=()=>{clearTimeout(timer);tag.remove();reject(Error('Verificação indisponível.'))};document.head.append(tag);
 }).catch(e=>{script=undefined;throw e});return script;
}
export function Turnstile({onToken,attempt}:{onToken:(s:string)=>void;attempt:number}){
 const el=useRef<HTMLDivElement>(null);const [error,E]=useState(''),[retry,R]=useState(0);
 useEffect(()=>{let live=true;let widget:Widget|undefined,id:string|undefined;onToken('');E('');
  async function init(){try{const response=await fetch('/api/request-config',{cache:'no-store'});if(!response.ok)throw Error('Verificação temporariamente indisponível.');const data=await response.json();if(typeof data.siteKey!=='string'||!data.siteKey)throw Error('Verificação indisponível.');widget=await loadWidget();if(!live||!el.current)return;id=widget.render(el.current,{sitekey:data.siteKey,action:'studio_request',theme:'dark',size:'flexible',callback:(t:string)=>{if(live){E('');onToken(t)}},'expired-callback':()=>{if(live)onToken('')},'error-callback':()=>{if(live){onToken('');E('Não foi possível verificar. Tente novamente.')}}});}catch(e){if(live)E(e instanceof Error?e.message:'Verificação indisponível.')}}
  void init();return()=>{live=false;if(id!==undefined)widget?.remove(id)};
 },[onToken,attempt,retry]);
 return <div className="turnstile-area"><div ref={el}/>{error&&<><small role="alert">{error}</small><button type="button" onClick={()=>R(n=>n+1)}>Repetir verificação</button></>}</div>
}
