-- Execute uma vez em um projeto Supabase novo. Não contém credenciais.
begin;
create table if not exists public.studio_admins (user_id uuid primary key references auth.users(id) on delete cascade);
alter table public.studio_admins enable row level security;
revoke all on public.studio_admins from anon, authenticated;
create or replace function public.is_studio_admin() returns boolean language sql stable security definer set search_path = '' as $$ select exists(select 1 from public.studio_admins where user_id = auth.uid()) $$;
revoke all on function public.is_studio_admin() from public;
grant execute on function public.is_studio_admin() to authenticated;
create table if not exists public.site_content (id smallint primary key check(id=1), content jsonb not null check(jsonb_typeof(content)='object'), revision integer not null default 1 check(revision>0));
alter table public.site_content enable row level security;
revoke all on public.site_content from anon, authenticated;
grant select on public.site_content to authenticated;
create policy "admin reads content" on public.site_content for select to authenticated using (public.is_studio_admin());
-- Publicação é atômica; nenhum acesso de escrita direto do navegador à tabela.
create or replace function public.publish_site(new_content jsonb, expected_revision integer) returns integer language plpgsql security definer set search_path='' as $$
declare next_revision integer;
begin
 if not public.is_studio_admin() then raise exception 'Acesso negado'; end if;
 if new_content is null or jsonb_typeof(new_content) is distinct from 'object' or octet_length(new_content::text)>524288 or jsonb_typeof(new_content->'sections') is distinct from 'array' or jsonb_typeof(new_content->'photos') is distinct from 'array' or jsonb_typeof(new_content->'promotions') is distinct from 'array' or jsonb_typeof(new_content->'flash') is distinct from 'array' or jsonb_typeof(new_content->'categories') is distinct from 'array' or (new_content ? 'prices' and jsonb_typeof(new_content->'prices') is distinct from 'array') then raise exception 'Conteúdo inválido'; end if;
 if expected_revision=0 then insert into public.site_content(id,content,revision) values(1,new_content,1) on conflict do nothing returning revision into next_revision;
 else update public.site_content set content=new_content,revision=revision+1 where id=1 and revision=expected_revision returning revision into next_revision; end if;
 if next_revision is null then raise exception 'Outra versão foi publicada. Recarregue antes de editar.'; end if;
 return next_revision;
end $$;
revoke all on function public.publish_site(jsonb,integer) from public;
grant execute on function public.publish_site(jsonb,integer) to authenticated;
-- Retorna somente itens públicos e campanhas não vencidas.
create or replace function public.read_public_site() returns jsonb language sql stable security definer set search_path='' as $$
 select jsonb_build_object('revision',revision,'content',content || jsonb_build_object(
 'photos',coalesce((select jsonb_agg(item order by ord) from jsonb_array_elements(content->'photos') with ordinality as x(item,ord) where item->'visible'='true'::jsonb),'[]'::jsonb),
 'promotions',coalesce((select jsonb_agg(item order by ord) from jsonb_array_elements(content->'promotions') with ordinality as x(item,ord) where item->'visible'='true'::jsonb and (coalesce(item->>'starts','')='' or item->>'starts'<=to_char(now() at time zone 'America/Sao_Paulo','YYYY-MM-DD')) and (coalesce(item->>'expires','')='' or item->>'expires'>=to_char(now() at time zone 'America/Sao_Paulo','YYYY-MM-DD'))),'[]'::jsonb),
 'prices',coalesce((select jsonb_agg(item order by ord) from jsonb_array_elements(coalesce(content->'prices','[]'::jsonb)) with ordinality as x(item,ord) where item->'visible'='true'::jsonb and (coalesce(item->>'expires','')='' or item->>'expires'>=to_char(now() at time zone 'America/Sao_Paulo','YYYY-MM-DD'))),'[]'::jsonb),
 'flash',coalesce((select jsonb_agg(item order by ord) from jsonb_array_elements(content->'flash') with ordinality as x(item,ord) where item->'visible'='true'::jsonb and (coalesce(item->>'starts','')='' or item->>'starts'<=to_char(now() at time zone 'America/Sao_Paulo','YYYY-MM-DD')) and (coalesce(item->>'expires','')='' or item->>'expires'>=to_char(now() at time zone 'America/Sao_Paulo','YYYY-MM-DD'))),'[]'::jsonb))) from public.site_content where id=1
$$;
revoke all on function public.read_public_site() from public;
grant execute on function public.read_public_site() to anon,authenticated;
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values ('portfolio','portfolio',true,5242880,array['image/webp']) on conflict(id) do nothing;
create policy "studio image upload" on storage.objects for insert to authenticated with check(bucket_id='portfolio' and public.is_studio_admin());
commit;
-- Depois de criar/convidar o usuário no Auth e confirmar o UUID:
-- insert into public.studio_admins(user_id) values ('UUID_REAL_DO_WERLLEY');
