const json=(data,status=200)=>new Response(JSON.stringify(data),{status,headers:{'content-type':'application/json; charset=utf-8','cache-control':'no-store','x-content-type-options':'nosniff'}});
const fail=(message,status)=>json({error:message},status);
function serverKey(key){if(typeof key!=='string')return false;if(key.startsWith('sb_secret_'))return true;try{const part=key.split('.')[1];return JSON.parse(atob(part.replace(/-/g,'+').replace(/_/g,'/'))).role==='service_role'}catch{return false}}
const validConfig=e=>Boolean(e.TURNSTILE_SITE_KEY&&e.TURNSTILE_SECRET_KEY&&e.SUPABASE_URL&&serverKey(e.SUPABASE_SERVER_KEY)&&e.REQUEST_LIMIT);
const str=(v,min,max)=>typeof v==='string'&&v.trim().length>=min&&v.trim().length<=max;
const uuid=/^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
const action='studio_request';
async function readBody(request){
 const reader=request.body?.getReader(); if(!reader)throw Error('empty');
 const decoder=new TextDecoder('utf-8',{fatal:true});let bytes=0,text='';
 try{while(true){const {done,value}=await reader.read();if(done)break;bytes+=value.length;if(bytes>16384){await reader.cancel();throw Error('large')}text+=decoder.decode(value,{stream:true})}text+=decoder.decode();return JSON.parse(text)}finally{reader.releaseLock()}
}
function fields(b){
 if(!b||typeof b!=='object'||!uuid.test(b.p_id||'')||!str(b.p_name,2,100)||!str(b.p_phone,10,25)||!/^\d{10,15}$/.test(b.p_phone.replace(/\D/g,''))||!str(b.p_style,1,120)||!str(b.p_area,1,100)||!str(b.p_size,1,100)||!str(b.p_idea,10,1200)||!str(b.p_reference,0,200)||b.p_consent!==true)return null;
 if(b.p_date!==null&&(typeof b.p_date!=='string'||!/^\d{4}-\d{2}-\d{2}$/.test(b.p_date)||!Number.isFinite(Date.parse(b.p_date))||new Date(b.p_date).toISOString().slice(0,10)!==b.p_date))return null;
 if(b.p_time!==null&&(!b.p_date||typeof b.p_time!=='string'||!/^([01]\d|2[0-3]):[0-5]\d$/.test(b.p_time)))return null;
 return {p_id:b.p_id,p_name:b.p_name.trim(),p_phone:b.p_phone.replace(/\D/g,''),p_style:b.p_style.trim(),p_area:b.p_area.trim(),p_size:b.p_size.trim(),p_idea:b.p_idea.trim(),p_reference:b.p_reference.trim(),p_date:b.p_date,p_time:b.p_time,p_consent:true};
}
export default {async fetch(request,env){
 const url=new URL(request.url);
 if(!url.pathname.startsWith('/api/'))return env.ASSETS.fetch(request);
 if(url.pathname==='/api/request-config'&&request.method==='GET')return validConfig(env)?json({siteKey:env.TURNSTILE_SITE_KEY}):fail('Envio temporariamente indisponível.',503);
 if(url.pathname!=='/api/requests')return fail('Rota não encontrada.',404);
 if(request.method!=='POST')return fail('Método não permitido.',405);
 if(!validConfig(env))return fail('Envio temporariamente indisponível.',503);
 if(request.headers.get('origin')!==url.origin)return fail('Origem não autorizada.',403);
 if(!/^application\/json(?:\s*;|$)/i.test(request.headers.get('content-type')||''))return fail('Formato inválido.',415);
 try{
  const ip=request.headers.get('CF-Connecting-IP')||'unknown';
  if(!(await env.REQUEST_LIMIT.limit({key:ip})).success)return fail('Muitas tentativas. Aguarde um minuto.',429);
  let body;try{body=await readBody(request)}catch{return fail('Pedido inválido ou grande demais.',400)}
  const payload=fields(body);if(!payload||!str(body.token,1,2048))return fail('Confira os dados e a verificação de segurança.',400);
  const form=new URLSearchParams({secret:env.TURNSTILE_SECRET_KEY,response:body.token});if(ip!=='unknown')form.set('remoteip',ip);
  const check=await fetch('https://challenges.cloudflare.com/turnstile/v0/siteverify',{method:'POST',body:form,signal:AbortSignal.timeout(8000)});
  if(!check.ok)return fail('Não foi possível verificar a segurança. Tente novamente.',503);
  const result=await check.json();if(result.success!==true||result.action!==action||result.hostname!==url.hostname)return fail('Verificação expirada ou inválida. Tente novamente.',403);
  const key=env.SUPABASE_SERVER_KEY;
  const headers={'apikey':key,'content-type':'application/json'};if(!key.startsWith('sb_secret_'))headers.authorization='Bearer '+key;
  const rpc=await fetch(new URL('/rest/v1/rpc/submit_studio_request',env.SUPABASE_URL),{method:'POST',headers,body:JSON.stringify(payload),signal:AbortSignal.timeout(10000)});
  if(!rpc.ok)return fail('Não foi possível registrar o pedido. Confira os dados ou tente novamente.',502);
  if(await rpc.json()!==payload.p_id)return fail('Não foi possível confirmar o protocolo. Tente novamente.',502);
  return json({id:payload.p_id},201);
 }catch{return fail('Envio temporariamente indisponível. Tente novamente.',503)}
}};
