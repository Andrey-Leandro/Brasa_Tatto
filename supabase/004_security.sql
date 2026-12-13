-- Brasa 5.3: execute somente APÓS o Worker 5.3 aceitar solicitações com Turnstile.
-- Não exclui dados. Encerra o caminho antigo direto do navegador.
begin;
revoke execute on function public.submit_studio_request(uuid,text,text,text,text,text,text,text,date,time,boolean) from public, anon, authenticated;
grant execute on function public.submit_studio_request(uuid,text,text,text,text,text,text,text,date,time,boolean) to service_role;
commit;
