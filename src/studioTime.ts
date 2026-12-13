const formatter=new Intl.DateTimeFormat('en-GB',{timeZone:'America/Sao_Paulo',year:'numeric',month:'2-digit',day:'2-digit',hour:'2-digit',minute:'2-digit',second:'2-digit',hourCycle:'h23'});
function asWallTime(instant:number){const parts=Object.fromEntries(formatter.formatToParts(new Date(instant)).map(p=>[p.type,p.value]));return `${parts.year}-${parts.month}-${parts.day}T${parts.hour}:${parts.minute}:${parts.second}`;}
export function studioUtc(local:string){
 const wall=local.length===16?local+':00':local;
 if(!/^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}$/.test(wall))throw Error('Informe a data e o horário de São Paulo.');
 const target=Date.parse(wall+'Z');if(!Number.isFinite(target)||new Date(target).toISOString().slice(0,19)!==wall)throw Error('Data ou horário inválido.');
 let candidate=target;for(let i=0;i<4;i++){const observed=asWallTime(candidate);if(observed===wall){if(asWallTime(candidate-3600000)===wall||asWallTime(candidate+3600000)===wall)throw Error('Horário ambíguo. Escolha outro.');return new Date(candidate).toISOString()}candidate+=target-Date.parse(observed+'Z')}
 throw Error('Horário inexistente no fuso de São Paulo. Escolha outro.');
}
export const studioDisplay=(value:string)=>new Date(value).toLocaleString('pt-BR',{timeZone:'America/Sao_Paulo',dateStyle:'short',timeStyle:'short'});
