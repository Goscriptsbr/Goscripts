-- GoPedido v43 — Excluir a própria conta (exigência da Play Store e da LGPD)
-- Rode no Supabase → SQL Editor (depois do v42). Pode rodar mais de uma vez.
--
-- Quem nunca teve loja: a conta é apagada de verdade.
-- Quem já teve loja: os dados pessoais e o login são apagados, mas o registro da loja e das vendas fica guardado,
--   sem o e-mail, pelos prazos legais (é o que a Política de Privacidade já diz).

create table if not exists public.ff_contas_excluidas (
  id uuid primary key default gen_random_uuid(),
  conta uuid not null,
  teve_loja boolean not null,
  excluida_em timestamptz not null default now()
);
alter table public.ff_contas_excluidas enable row level security;
revoke all on public.ff_contas_excluidas from anon, authenticated;
grant all on public.ff_contas_excluidas to service_role;

-- O que impede de excluir agora (a tela mostra antes de pedir a confirmação)
create or replace function public.ff_conta_situacao()
returns json language plpgsql stable security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_email text; v_plano text; v_ate date;
begin
  if v_uid is null then raise exception 'sem_login'; end if;
  select lower(email) into v_email from auth.users where id = v_uid;
  select plano, valido_ate into v_plano, v_ate from public.ff_assinaturas
   where lower(email) = v_email and plano <> 'gratis' and valido_ate >= public.ff_hoje_sp();
  return json_build_object('email', v_email, 'admin', public.ff_is_admin(),
    'lojas', coalesce((select json_agg(nome order by criado_em) from public.ff_lojas where dono = v_uid and excluida_em is null), '[]'::json),
    'plano', v_plano, 'plano_ate', v_ate);
end $$;

create or replace function public.ff_excluir_conta(p_confirma text)
returns json language plpgsql volatile security definer set search_path = public as $$
declare v_uid uuid := auth.uid(); v_email text; v_loja boolean; r record; v_tem boolean;
begin
  if v_uid is null then raise exception 'sem_login'; end if;
  if upper(trim(coalesce(p_confirma, ''))) <> 'EXCLUIR' then raise exception 'conta_confirma'; end if;
  select lower(email) into v_email from auth.users where id = v_uid for update;
  if not found then raise exception 'sem_login'; end if;
  if public.ff_is_admin() then raise exception 'conta_admin'; end if;
  if to_regprocedure('public.is_admin()') is not null then   -- administrador dos convites, que usam este mesmo banco
    execute 'select public.is_admin()' into v_tem;
    if v_tem then raise exception 'conta_admin'; end if;
  end if;
  if exists (select 1 from public.ff_lojas where dono = v_uid and excluida_em is null) then raise exception 'conta_com_loja'; end if;

  -- Este banco também é usado por outros projetos: se a conta tiver algo fora do GoPedido, não mexe
  for r in
    select c.conrelid::regclass::text as tabela, a.attname as coluna
      from pg_constraint c join pg_class t on t.oid = c.conrelid join pg_namespace n on n.oid = t.relnamespace
      join pg_attribute a on a.attrelid = c.conrelid and a.attnum = c.conkey[1]
     where c.contype = 'f' and c.confrelid = 'auth.users'::regclass and n.nspname not in ('auth', 'storage') and t.relname not like 'ff\_%'
  loop
    execute format('select exists (select 1 from %s where %I = $1)', r.tabela, r.coluna) into v_tem using v_uid;
    if v_tem then raise exception 'conta_outro_projeto'; end if;
  end loop;

  v_loja := exists (select 1 from public.ff_lojas where dono = v_uid);

  -- dados pessoais do GoPedido
  delete from public.ff_push where user_id = v_uid;
  delete from public.ff_push_moto where ent_id = v_uid::text;
  delete from public.ff_enderecos where cliente_id = v_uid;
  delete from public.ff_clientes where id = v_uid;
  delete from public.ff_equipe where user_id = v_uid or dono = v_uid;
  delete from public.ff_boasvindas where usuario = v_uid;
  delete from public.ff_assinaturas where lower(email) = v_email;
  update public.ff_pedidos set cliente_id = null where cliente_id = v_uid;   -- o pedido continua com a loja

  insert into public.ff_contas_excluidas (conta, teve_loja) values (v_uid, v_loja);

  if v_loja then
    update public.ff_lojas_excluidas set dono_email = '' where dono = v_uid;
    delete from auth.identities where user_id = v_uid;
    delete from auth.sessions where user_id = v_uid;
    update auth.users set email = 'excluida-' || v_uid || '@conta-excluida.invalid', encrypted_password = '', raw_user_meta_data = '{}'::jsonb,
           phone = null, banned_until = '2999-01-01', updated_at = now() where id = v_uid;
  else
    delete from auth.users where id = v_uid;
  end if;
  return json_build_object('ok', true);
end $$;

revoke all on function public.ff_conta_situacao(), public.ff_excluir_conta(text) from public, anon;
grant execute on function public.ff_conta_situacao(), public.ff_excluir_conta(text) to authenticated;

notify pgrst, 'reload schema';
