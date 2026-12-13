-- Brasa Tattoo 5.2. Execute no projeto existente após 001 e 002.
begin;
create table if not exists public.studio_requests (
 id uuid primary key,
 name text not null check(char_length(trim(name)) between 2 and 100),
 phone text not null check(phone ~ '^[0-9]{10,15}$'),
 style text not null check(char_length(style) <= 120),
 body_area text not null check(char_length(trim(body_area)) between 1 and 100),
 size text not null check(char_length(trim(size)) between 1 and 100),
 idea text not null check(char_length(trim(idea)) between 10 and 1200),
 reference text not null default '' check(char_length(reference) <= 200),
 preferred_date date, preferred_time time,
 consent_at timestamptz not null default now(),
 created_at timestamptz not null default now(),
 status text not null default 'pending' check(status in ('pending','quoted','confirmed','declined')),
 amount numeric(12,2) check(amount >= 0),
 deposit numeric(12,2) check(deposit >= 0 and deposit <= amount),
 client_id uuid references public.studio_clients(id) on delete set null,
 quote_id uuid references public.studio_quotes(id) on delete set null,
 session_id uuid references public.studio_sessions(id) on delete set null
);
alter table public.studio_requests enable row level security;
revoke all on public.studio_requests from public, anon, authenticated;
grant select on public.studio_requests to authenticated;
drop policy if exists studio_requests_admin_read on public.studio_requests;
create policy studio_requests_admin_read on public.studio_requests for select to authenticated using (public.is_studio_admin());
create index if not exists studio_requests_created_idx on public.studio_requests(created_at desc);

-- Visitantes só podem enviar campos permitidos, sem acesso de leitura ou alteração.
create or replace function public.submit_studio_request(p_id uuid, p_name text, p_phone text, p_style text, p_area text, p_size text, p_idea text, p_reference text, p_date date, p_time time, p_consent boolean)
returns uuid language plpgsql security definer set search_path = '' as $$
begin
 if p_consent is distinct from true then raise exception 'Autorize o envio dos dados para o orçamento.'; end if;
 if p_date is not null and p_date < (now() at time zone 'America/Sao_Paulo')::date then raise exception 'Escolha uma data futura ou de hoje.'; end if;
 if p_time is not null and p_date is null then raise exception 'Informe uma data para o horário desejado.'; end if;
 insert into public.studio_requests(id,name,phone,style,body_area,size,idea,reference,preferred_date,preferred_time)
 values(p_id,trim(p_name),regexp_replace(p_phone,'[^0-9]','','g'),trim(p_style),trim(p_area),trim(p_size),trim(p_idea),coalesce(trim(p_reference),''),p_date,p_time)
 on conflict(id) do nothing;
 return p_id;
end $$;
revoke all on function public.submit_studio_request(uuid,text,text,text,text,text,text,text,date,time,boolean) from public, anon, authenticated;
grant execute on function public.submit_studio_request(uuid,text,text,text,text,text,text,text,date,time,boolean) to anon, authenticated;

-- A cotação/confirmacao ocorre em uma única transação. O conflito de agenda de 002 permanece ativo.
create or replace function public.resolve_studio_request(p_id uuid,p_status text,p_amount numeric,p_deposit numeric,p_start timestamptz,p_end timestamptz)
returns void language plpgsql security definer set search_path = '' as $$
declare r public.studio_requests%rowtype; c uuid; q uuid; s uuid; description text;
begin
 if not public.is_studio_admin() then raise exception 'Acesso negado'; end if;
 select * into r from public.studio_requests where id=p_id for update;
 if not found then raise exception 'Solicitação não encontrada'; end if;
 if r.status in ('confirmed','declined') then raise exception 'Solicitação já encerrada'; end if;
 if p_status = 'declined' then update public.studio_requests set status='declined' where id=p_id; return; end if;
 if p_status not in ('quoted','confirmed') or p_status is null then raise exception 'Status inválido'; end if;
 if p_amount is null or p_deposit is null or p_amount < 0 or p_deposit < 0 or p_deposit > p_amount then raise exception 'Confira os valores do orçamento e sinal.'; end if;
 if p_status='confirmed' and (p_start is null or p_end is null or p_end<=p_start or p_start<now()) then raise exception 'Informe início futuro e término posterior.'; end if;
 -- Serializa conversões pelo telefone, reaproveitando cliente quando possível.
 perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(r.phone,0));
 c:=r.client_id;
 if c is null then select id into c from public.studio_clients where regexp_replace(phone,'[^0-9]','','g')=r.phone order by created_at limit 1; end if;
 if c is null then insert into public.studio_clients(name,phone) values(r.name,r.phone) returning id into c; end if;
 description:=left(r.style||' · '||r.body_area||' · '||r.size||E'\n'||r.idea||case when r.reference<>'' then E'\nInspiração: '||r.reference else '' end,2000);
 q:=r.quote_id;
 if q is null then insert into public.studio_quotes(client_id,description,amount,deposit) values(c,description,p_amount,p_deposit) returning id into q;
 else update public.studio_quotes set amount=p_amount,deposit=p_deposit where id=q; end if;
 if p_status='confirmed' then
 insert into public.studio_sessions(client_id,title,starts_at,ends_at,status) values(c,left('Tattoo · '||r.name||' · '||r.style,160),p_start,p_end,'confirmed') returning id into s;
 end if;
 update public.studio_requests set status=p_status,amount=p_amount,deposit=p_deposit,client_id=c,quote_id=q,session_id=s where id=p_id;
end $$;
revoke all on function public.resolve_studio_request(uuid,text,numeric,numeric,timestamptz,timestamptz) from public, anon, authenticated;
grant execute on function public.resolve_studio_request(uuid,text,numeric,numeric,timestamptz,timestamptz) to authenticated;
commit;
