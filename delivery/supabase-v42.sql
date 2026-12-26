-- GoPedido v42 — Loja de Mão de obra e serviços (orçamentos com assinatura do cliente) e avisos no app Android
-- Rode no Supabase → SQL Editor (depois do v41). Depois publique de novo a função ff-email.
-- Pode rodar mais de uma vez.

-- 1) Novo tipo de loja
alter table public.ff_lojas drop constraint if exists ff_lojas_tipo_check;
alter table public.ff_lojas add constraint ff_lojas_tipo_check
  check (tipo in ('restaurante','mercado','farmacia','pet','bebidas','variedades','outros','agenda','assinatura','servicos'));

-- 2) Serviços salvos com preço (para montar o próximo orçamento mais rápido)
create table if not exists public.ff_orc_servicos (
  id uuid primary key default gen_random_uuid(),
  loja_id uuid not null references public.ff_lojas(id) on delete cascade,
  nome text not null check (length(trim(nome)) between 1 and 120),
  un text not null default 'un' check (length(un) between 1 and 10),
  preco numeric(12,2) not null default 0 check (preco between 0 and 1000000),
  criado_em timestamptz not null default now()
);
create unique index if not exists ff_orc_servicos_uni on public.ff_orc_servicos (loja_id, lower(nome));
alter table public.ff_orc_servicos enable row level security;
drop policy if exists ff_orc_servicos_gerir on public.ff_orc_servicos;
create policy ff_orc_servicos_gerir on public.ff_orc_servicos for all to authenticated
  using (public.ff_minha_loja(loja_id)) with check (public.ff_minha_loja(loja_id));
revoke all on public.ff_orc_servicos from anon, authenticated;
grant select, insert, update, delete on public.ff_orc_servicos to authenticated;
grant all on public.ff_orc_servicos to service_role;

-- 3) Orçamentos
--    pedido = o cliente pediu pelo site · rascunho · enviado · aprovado · recusado · pago · cancelado
create table if not exists public.ff_orcamentos (
  id uuid primary key default gen_random_uuid(),
  loja_id uuid not null references public.ff_lojas(id) on delete cascade,
  numero int not null,
  token text not null unique default replace(gen_random_uuid()::text, '-', '') || substr(replace(gen_random_uuid()::text, '-', ''), 1, 8),
  status text not null default 'rascunho' check (status in ('pedido','rascunho','enviado','aprovado','recusado','pago','cancelado')),
  origem text not null default 'painel' check (origem in ('painel','site')),
  cliente_nome text not null check (length(trim(cliente_nome)) between 2 and 100),
  cliente_telefone text not null default '' check (length(cliente_telefone) <= 30),
  cliente_email text not null default '' check (cliente_email = '' or (length(cliente_email) <= 160 and cliente_email ~ '^[^\s@"<>,;]+@[^\s@"<>,;]+\.[^\s@"<>,;]{2,}$')),
  cliente_endereco text not null default '' check (length(cliente_endereco) <= 300),
  pedido_texto text not null default '' check (length(pedido_texto) <= 2000),
  titulo text not null default '' check (length(titulo) <= 120),
  itens jsonb not null default '[]'::jsonb,
  subtotal numeric(12,2) not null default 0,
  desconto numeric(12,2) not null default 0,
  total numeric(12,2) not null default 0,
  prazo text not null default '' check (length(prazo) <= 120),
  pagamento text not null default '' check (length(pagamento) <= 300),
  obs text not null default '' check (length(obs) <= 2000),
  validade date,
  criado_em timestamptz not null default now(),
  atualizado_em timestamptz not null default now(),
  enviado_em timestamptz,
  visto_em timestamptz,
  aprovado_em timestamptz,
  aprovado_por text not null default '' check (aprovado_por in ('','cliente','loja')),
  recusado_em timestamptz,
  recusado_motivo text not null default '' check (length(recusado_motivo) <= 300),
  pago_em timestamptz,
  pago_forma text not null default '',
  lancamento_id uuid,
  retorno_em date,
  retorno_aviso_em timestamptz,
  avisos jsonb not null default '{}'::jsonb,
  unique (loja_id, numero)
);
create index if not exists ff_orcamentos_loja_idx on public.ff_orcamentos (loja_id, criado_em desc);
create index if not exists ff_orcamentos_retorno_idx on public.ff_orcamentos (retorno_em) where retorno_em is not null and retorno_aviso_em is null;
alter table public.ff_orcamentos enable row level security;
drop policy if exists ff_orcamentos_ver on public.ff_orcamentos;
create policy ff_orcamentos_ver on public.ff_orcamentos for select to authenticated using (public.ff_minha_loja(loja_id));
revoke all on public.ff_orcamentos from anon, authenticated;
grant select on public.ff_orcamentos to authenticated;   -- gravar, só pelas funções abaixo
grant all on public.ff_orcamentos to service_role;

-- 4) Assinaturas: guarda exatamente o que foi assinado. Ninguém altera nem apaga pelo site.
create table if not exists public.ff_orc_assinaturas (
  orcamento_id uuid primary key references public.ff_orcamentos(id) on delete cascade,
  loja_id uuid not null,
  nome text not null,
  email text not null,
  desenho text not null,
  ip text not null default '',
  aparelho text not null default '',
  conteudo jsonb not null,
  hash text not null,
  assinado_em timestamptz not null default now()
);
alter table public.ff_orc_assinaturas enable row level security;
drop policy if exists ff_orc_assinaturas_ver on public.ff_orc_assinaturas;
create policy ff_orc_assinaturas_ver on public.ff_orc_assinaturas for select to authenticated using (public.ff_minha_loja(loja_id));
revoke all on public.ff_orc_assinaturas from anon, authenticated;
grant select on public.ff_orc_assinaturas to authenticated;
revoke all on public.ff_orc_assinaturas from service_role;
grant select, insert on public.ff_orc_assinaturas to service_role;

create or replace function public.ff_orc_assinatura_fixa()
returns trigger language plpgsql as $$ begin raise exception 'assinatura_fixa'; end $$;
drop trigger if exists ff_orc_assinatura_fixa on public.ff_orc_assinaturas;
create trigger ff_orc_assinatura_fixa before update on public.ff_orc_assinaturas
  for each row execute function public.ff_orc_assinatura_fixa();

-- Códigos de confirmação (só o servidor vê; guarda embaralhado)
create table if not exists public.ff_orc_codigos (
  id uuid primary key default gen_random_uuid(),
  orcamento_id uuid not null references public.ff_orcamentos(id) on delete cascade,
  email text not null,
  codigo_hash text not null,
  tentativas int not null default 0,
  usado boolean not null default false,
  criado_em timestamptz not null default now()
);
create index if not exists ff_orc_codigos_idx on public.ff_orc_codigos (orcamento_id, criado_em desc);
alter table public.ff_orc_codigos enable row level security;
revoke all on public.ff_orc_codigos from anon, authenticated;
grant all on public.ff_orc_codigos to service_role;

-- 5) O conteúdo que o cliente assina, e a "impressão digital" dele
create or replace function public.ff_orc_conteudo(o public.ff_orcamentos)
returns jsonb language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'loja', l.nome, 'loja_cnpj', coalesce(l.cnpj, ''), 'loja_telefone', coalesce(l.telefone, ''),
    'numero', o.numero, 'titulo', o.titulo, 'cliente', o.cliente_nome, 'cliente_telefone', o.cliente_telefone,
    'cliente_endereco', o.cliente_endereco, 'itens', o.itens, 'subtotal', o.subtotal, 'desconto', o.desconto, 'total', o.total,
    'prazo', o.prazo, 'pagamento', o.pagamento, 'obs', o.obs, 'validade', o.validade)
  from public.ff_lojas l where l.id = o.loja_id
$$;
create or replace function public.ff_orc_hash(c jsonb)
returns text language sql immutable as $$ select encode(sha256(convert_to(c::text, 'UTF8')), 'hex') $$;
revoke all on function public.ff_orc_conteudo(public.ff_orcamentos), public.ff_orc_hash(jsonb) from public, anon, authenticated;

-- Depois de aprovado, o que foi combinado não muda mais
create or replace function public.ff_orc_trava()
returns trigger language plpgsql as $$
begin
  if old.status in ('aprovado','pago') and
     (new.itens, new.subtotal, new.desconto, new.total, new.prazo, new.pagamento, new.obs, new.validade, new.titulo, new.numero,
      new.cliente_nome, new.cliente_telefone, new.cliente_endereco)
     is distinct from
     (old.itens, old.subtotal, old.desconto, old.total, old.prazo, old.pagamento, old.obs, old.validade, old.titulo, old.numero,
      old.cliente_nome, old.cliente_telefone, old.cliente_endereco) then
    raise exception 'orcamento_travado';
  end if;
  new.atualizado_em := now();
  return new;
end $$;
drop trigger if exists ff_orc_trava on public.ff_orcamentos;
create trigger ff_orc_trava before update on public.ff_orcamentos for each row execute function public.ff_orc_trava();

create or replace function public.ff_orc_proximo(p_loja uuid)
returns int language plpgsql volatile security definer set search_path = public as $$
declare n int;
begin
  perform pg_advisory_xact_lock(hashtext('orcamento:' || p_loja::text));
  select coalesce(max(numero), 0) + 1 into n from public.ff_orcamentos where loja_id = p_loja;
  return n;
end $$;
revoke all on function public.ff_orc_proximo(uuid) from public, anon, authenticated;

-- 6) Funções do profissional
create or replace function public.ff_orc_salvar(p_loja uuid, p_id uuid, p_dados jsonb)
returns public.ff_orcamentos language plpgsql volatile security definer set search_path = public as $$
declare
  o public.ff_orcamentos; it jsonb; v_itens jsonb := '[]'::jsonb; v_qtd numeric; v_preco numeric; v_sub numeric := 0; v_desc numeric;
begin
  perform public.ff_pdv_loja(p_loja, array['dono','admin']);
  if jsonb_typeof(p_dados -> 'itens') is distinct from 'array' or jsonb_array_length(p_dados -> 'itens') not between 1 and 100 then raise exception 'orc_itens'; end if;
  for it in select * from jsonb_array_elements(p_dados -> 'itens') loop
    begin v_qtd := round((it ->> 'qtd')::numeric, 3); v_preco := round((it ->> 'preco')::numeric, 2);
    exception when others then raise exception 'orc_itens'; end;
    if v_qtd is null or v_preco is null or not (v_qtd > 0 and v_qtd <= 100000) or not (v_preco >= 0 and v_preco <= 1000000)
       or length(trim(coalesce(it ->> 'nome', ''))) < 1 then raise exception 'orc_itens'; end if;
    v_itens := v_itens || jsonb_build_object('nome', left(trim(it ->> 'nome'), 200), 'un', left(coalesce(nullif(trim(it ->> 'un'), ''), 'un'), 10),
                                         'qtd', v_qtd, 'preco', v_preco, 'total', round(v_qtd * v_preco, 2));
    v_sub := v_sub + round(v_qtd * v_preco, 2);
  end loop;
  v_desc := round(coalesce(nullif(p_dados ->> 'desconto', '')::numeric, 0), 2);
  if v_desc < 0 or v_desc > v_sub then raise exception 'orc_desconto'; end if;
  if v_sub > 100000000 then raise exception 'orc_itens'; end if;
  if p_id is null then
    insert into public.ff_orcamentos (loja_id, numero, cliente_nome) values (p_loja, public.ff_orc_proximo(p_loja), 'Cliente') returning * into o;
  else
    select * into o from public.ff_orcamentos where id = p_id and loja_id = p_loja for update;
    if o.id is null then raise exception 'orc_nao_encontrado'; end if;
    if o.status in ('aprovado','pago','cancelado') then raise exception 'orcamento_travado'; end if;
  end if;
  update public.ff_orcamentos set
    status = case when o.status = 'enviado' then 'enviado' else 'rascunho' end,
    cliente_nome = left(trim(coalesce(p_dados ->> 'cliente_nome', '')), 100), cliente_telefone = left(trim(coalesce(p_dados ->> 'cliente_telefone', '')), 30),
    cliente_email = lower(trim(coalesce(p_dados ->> 'cliente_email', ''))), cliente_endereco = left(trim(coalesce(p_dados ->> 'cliente_endereco', '')), 300),
    titulo = left(trim(coalesce(p_dados ->> 'titulo', '')), 120), itens = v_itens, subtotal = v_sub, desconto = v_desc, total = v_sub - v_desc,
    prazo = left(trim(coalesce(p_dados ->> 'prazo', '')), 120), pagamento = left(trim(coalesce(p_dados ->> 'pagamento', '')), 300),
    obs = left(trim(coalesce(p_dados ->> 'obs', '')), 2000), validade = nullif(p_dados ->> 'validade', '')::date
  where id = o.id returning * into o;
  return o;
end $$;

-- Libera o link para o cliente (chamada ao mandar por WhatsApp ou e-mail)
create or replace function public.ff_orc_enviar(p_id uuid)
returns public.ff_orcamentos language plpgsql volatile security definer set search_path = public as $$
declare o public.ff_orcamentos;
begin
  select * into o from public.ff_orcamentos where id = p_id for update;
  if o.id is null then raise exception 'orc_nao_encontrado'; end if;
  perform public.ff_pdv_loja(o.loja_id, array['dono','admin']);
  if o.status = 'cancelado' or o.status = 'pedido' or jsonb_array_length(o.itens) = 0 then raise exception 'orc_situacao'; end if;
  if o.status in ('rascunho','recusado') then
    update public.ff_orcamentos set status = 'enviado', enviado_em = now(), visto_em = null, recusado_em = null, recusado_motivo = '' where id = p_id returning * into o;
  end if;
  return o;
end $$;

-- Mudar a situação: aprovado (combinado por fora), pago, desfazer pagamento, cancelado
create or replace function public.ff_orc_situacao(p_id uuid, p_status text, p_forma text default 'pix')
returns public.ff_orcamentos language plpgsql volatile security definer set search_path = public as $$
declare o public.ff_orcamentos; j json;
begin
  select * into o from public.ff_orcamentos where id = p_id for update;
  if o.id is null then raise exception 'orc_nao_encontrado'; end if;
  perform public.ff_pdv_loja(o.loja_id, array['dono','admin']);
  if p_status = 'aprovado' and o.status in ('rascunho','enviado','recusado') then
    update public.ff_orcamentos set status = 'aprovado', aprovado_em = now(), aprovado_por = 'loja' where id = p_id returning * into o;
  elsif p_status = 'aprovado' and o.status = 'pago' then
    if o.lancamento_id is not null and exists (select 1 from public.ff_caixa_mov where id = o.lancamento_id and cancelado_em is null) then
      perform public.ff_lanc_cancelar(o.lancamento_id); end if;
    update public.ff_orcamentos set status = 'aprovado', pago_em = null, pago_forma = '', lancamento_id = null where id = p_id returning * into o;
  elsif p_status = 'pago' and o.status = 'aprovado' then
    if p_forma not in ('dinheiro','pix','credito','debito','outro') then raise exception 'pagamento_invalido'; end if;
    if o.total > 0 then
      j := public.ff_lancar(o.loja_id, 'receita', o.total, 'Orçamento nº ' || o.numero || ' · ' || o.cliente_nome, 'Serviços', p_forma, public.ff_hoje_sp());
    end if;
    update public.ff_orcamentos set status = 'pago', pago_em = now(), pago_forma = p_forma, lancamento_id = (j ->> 'id')::uuid where id = p_id returning * into o;
  elsif p_status = 'cancelado' and o.status in ('pedido','rascunho','enviado','recusado','aprovado') then
    update public.ff_orcamentos set status = 'cancelado', retorno_em = null where id = p_id returning * into o;
  else raise exception 'orc_situacao';
  end if;
  return o;
end $$;

-- Lembrar o cliente de voltar (ex.: limpeza do ar-condicionado). p_meses = 0 desliga.
create or replace function public.ff_orc_retorno(p_id uuid, p_meses int)
returns public.ff_orcamentos language plpgsql volatile security definer set search_path = public as $$
declare o public.ff_orcamentos;
begin
  select * into o from public.ff_orcamentos where id = p_id for update;
  if o.id is null then raise exception 'orc_nao_encontrado'; end if;
  perform public.ff_pdv_loja(o.loja_id, array['dono','admin']);
  if p_meses not in (0, 1, 3, 6, 12) or o.status not in ('aprovado','pago') then raise exception 'orc_situacao'; end if;
  if p_meses > 0 and o.cliente_email = '' then raise exception 'orc_sem_email'; end if;
  update public.ff_orcamentos set retorno_aviso_em = null,
    retorno_em = case when p_meses = 0 then null else (public.ff_hoje_sp() + make_interval(months => p_meses))::date end where id = p_id returning * into o;
  return o;
end $$;

-- 7) Funções do cliente (quem tem o link)
create or replace function public.ff_orc_ver(p_token text)
returns json language plpgsql volatile security definer set search_path = public as $$
declare o public.ff_orcamentos; l public.ff_lojas; a public.ff_orc_assinaturas; c jsonb; aberto boolean;
begin
  select * into o from public.ff_orcamentos where token = p_token;
  if o.id is null then return null; end if;
  select * into l from public.ff_lojas where id = o.loja_id;
  select * into a from public.ff_orc_assinaturas where orcamento_id = o.id;
  aberto := o.status in ('enviado','aprovado','recusado','pago');
  if o.status = 'enviado' and o.visto_em is null then update public.ff_orcamentos set visto_em = now() where id = o.id; end if;
  -- depois de assinado, mostra sempre a versão assinada
  if a.orcamento_id is not null then c := a.conteudo; elsif aberto then c := public.ff_orc_conteudo(o); end if;
  return json_build_object(
    'loja', json_build_object('nome', l.nome, 'slug', l.slug, 'cor', l.cor, 'imagem_url', l.imagem_url, 'telefone', l.telefone, 'endereco', l.endereco, 'cnpj', l.cnpj)::jsonb
      || case when o.status = 'aprovado' and l.aceita_pix then jsonb_build_object('pix_tipo', l.pix_tipo, 'pix_chave', l.pix_chave, 'pix_nome', l.pix_nome, 'pix_cidade', l.pix_cidade) else '{}'::jsonb end,
    'numero', o.numero, 'status', case when o.status = 'rascunho' then 'pedido' else o.status end, 'cliente_nome', o.cliente_nome,
    'pedido_texto', o.pedido_texto, 'criado_em', o.criado_em, 'enviado_em', o.enviado_em, 'aprovado_em', o.aprovado_em, 'aprovado_por', o.aprovado_por,
    'pago_em', o.pago_em, 'pago_forma', o.pago_forma, 'vencido', o.status = 'enviado' and o.validade < public.ff_hoje_sp(),
    -- o e-mail aparece mascarado: quem tem o link não precisa vê-lo inteiro
    'email_dica', case when o.cliente_email = '' then '' else regexp_replace(o.cliente_email, '^(.).*(@.*)$', '\1•••\2') end,
    'conteudo', c, 'hash', case when c is null then null else public.ff_orc_hash(c) end,
    'assinatura', case when a.orcamento_id is null then null else json_build_object('nome', a.nome, 'email', regexp_replace(a.email, '^(.).*(@.*)$', '\1•••\2'),
      'desenho', a.desenho, 'hash', a.hash, 'assinado_em', a.assinado_em) end);
end $$;

create or replace function public.ff_orc_recusar(p_token text, p_motivo text default '')
returns void language plpgsql volatile security definer set search_path = public as $$
begin
  update public.ff_orcamentos set status = 'recusado', recusado_em = now(), recusado_motivo = left(trim(coalesce(p_motivo, '')), 300)
   where token = p_token and status = 'enviado';
  if not found then raise exception 'orc_situacao'; end if;
end $$;

-- Cliente pede um orçamento pela página do profissional
create or replace function public.ff_orc_pedir(p_slug text, p_dados jsonb)
returns json language plpgsql volatile security definer set search_path = public as $$
declare l public.ff_lojas; o public.ff_orcamentos; v_tel text := left(trim(coalesce(p_dados ->> 'telefone', '')), 30); v_email text := lower(trim(coalesce(p_dados ->> 'email', '')));
begin
  select * into l from public.ff_lojas where slug = p_slug and tipo = 'servicos' and ativa and verificacao = 'verificada' and excluida_em is null;
  if l.id is null or public.ff_bloqueio_loja(l.id) <> '' then raise exception 'orc_loja'; end if;
  if length(trim(coalesce(p_dados ->> 'nome', ''))) < 2 then raise exception 'nome_obrigatorio'; end if;
  if length(regexp_replace(v_tel, '\D', '', 'g')) not between 10 and 13 then raise exception 'telefone_invalido'; end if;
  if v_email <> '' and v_email !~ '^[^\s@"<>,;]+@[^\s@"<>,;]+\.[^\s@"<>,;]{2,}$' then raise exception 'email_invalido'; end if;
  if length(trim(coalesce(p_dados ->> 'texto', ''))) < 10 then raise exception 'orc_texto'; end if;
  perform pg_advisory_xact_lock(hashtext('orc_pedir:' || l.id::text));
  if (select count(*) from public.ff_orcamentos where loja_id = l.id and origem = 'site' and criado_em > now() - interval '1 day') >= 60
     or (select count(*) from public.ff_orcamentos where loja_id = l.id and origem = 'site' and criado_em > now() - interval '1 day'
          and public.ff_tel_chave(cliente_telefone) = public.ff_tel_chave(v_tel)) >= 3 then raise exception 'orc_limite'; end if;
  insert into public.ff_orcamentos (loja_id, numero, status, origem, cliente_nome, cliente_telefone, cliente_email, cliente_endereco, pedido_texto)
  values (l.id, public.ff_orc_proximo(l.id), 'pedido', 'site', left(trim(p_dados ->> 'nome'), 100), v_tel, v_email,
          left(trim(coalesce(p_dados ->> 'endereco', '')), 300), left(trim(p_dados ->> 'texto'), 2000)) returning * into o;
  return json_build_object('token', o.token, 'numero', o.numero);
end $$;

-- 8) Assinar: só o servidor (função ff-email) chama, depois de receber o código do cliente
create or replace function public.ff_orc_assinar(p_token text, p_codigo_hash text, p_nome text, p_desenho text, p_hash text, p_ip text, p_aparelho text)
returns json language plpgsql volatile security definer set search_path = public as $$
declare o public.ff_orcamentos; k public.ff_orc_codigos; c jsonb;
begin
  select * into o from public.ff_orcamentos where token = p_token for update;
  if o.id is null then return json_build_object('erro', 'orc_nao_encontrado'); end if;
  if o.status <> 'enviado' then return json_build_object('erro', 'orc_situacao'); end if;
  if o.validade < public.ff_hoje_sp() then return json_build_object('erro', 'orc_vencido'); end if;
  select * into k from public.ff_orc_codigos where orcamento_id = o.id order by criado_em desc limit 1 for update;
  if k.id is null or k.usado or k.criado_em < now() - interval '15 minutes' or k.tentativas >= 5 then return json_build_object('erro', 'orc_codigo_vencido'); end if;
  if k.codigo_hash <> p_codigo_hash then
    update public.ff_orc_codigos set tentativas = tentativas + 1 where id = k.id;   -- devolve o erro (sem raise) para a tentativa ficar contada
    return json_build_object('erro', 'orc_codigo');
  end if;
  c := public.ff_orc_conteudo(o);
  if public.ff_orc_hash(c) <> p_hash then return json_build_object('erro', 'orc_mudou'); end if;
  if length(trim(coalesce(p_nome, ''))) < 5 then return json_build_object('erro', 'nome_obrigatorio'); end if;
  if coalesce(p_desenho, '') !~ '^data:image/jpeg;base64,[A-Za-z0-9+/=]+$' or length(p_desenho) not between 500 and 200000 then return json_build_object('erro', 'orc_desenho'); end if;
  update public.ff_orc_codigos set usado = true where id = k.id;
  insert into public.ff_orc_assinaturas (orcamento_id, loja_id, nome, email, desenho, ip, aparelho, conteudo, hash)
  values (o.id, o.loja_id, left(trim(p_nome), 100), k.email, p_desenho, left(coalesce(p_ip, ''), 60), left(coalesce(p_aparelho, ''), 300), c, p_hash);
  update public.ff_orcamentos set status = 'aprovado', aprovado_em = now(), aprovado_por = 'cliente',
    cliente_email = case when cliente_email = '' then k.email else cliente_email end where id = o.id;
  return json_build_object('ok', true, 'id', o.id);
end $$;

revoke all on function public.ff_orc_salvar(uuid, uuid, jsonb), public.ff_orc_enviar(uuid), public.ff_orc_situacao(uuid, text, text),
  public.ff_orc_retorno(uuid, int), public.ff_orc_ver(text), public.ff_orc_recusar(text, text), public.ff_orc_pedir(text, jsonb),
  public.ff_orc_assinar(text, text, text, text, text, text, text) from public, anon, authenticated;
grant execute on function public.ff_orc_salvar(uuid, uuid, jsonb), public.ff_orc_enviar(uuid), public.ff_orc_situacao(uuid, text, text), public.ff_orc_retorno(uuid, int) to authenticated;
grant execute on function public.ff_orc_ver(text), public.ff_orc_recusar(text, text), public.ff_orc_pedir(text, jsonb) to anon, authenticated;
grant execute on function public.ff_orc_assinar(text, text, text, text, text, text, text) to service_role;

-- 9) Avisos para o profissional: pedido novo, aprovado e recusado
create or replace function public.ff_orc_push_tg()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if (tg_op = 'INSERT' and new.status = 'pedido')
     or (tg_op = 'UPDATE' and new.status is distinct from old.status and (new.status = 'recusado' or (new.status = 'aprovado' and new.aprovado_por = 'cliente' and old.status = 'enviado'))) then
    perform public.ff_chamar_push(jsonb_build_object('acao', 'push_orc', 'id', new.id));
  end if;
  return null;
end $$;
drop trigger if exists ff_orc_push on public.ff_orcamentos;
create trigger ff_orc_push after insert or update of status on public.ff_orcamentos for each row execute function public.ff_orc_push_tg();

-- 10) Aparelhos com o app Android: guardados na mesma lista dos avisos do navegador, com "fcm:" na frente
create or replace function public.ff_push_app(p_token text, p_aparelho text default '')
returns void language plpgsql volatile security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception 'sem_login'; end if;
  if coalesce(p_token, '') !~ '^[A-Za-z0-9_:-]+$' or length(p_token) not between 50 and 900 then raise exception 'aparelho_invalido'; end if;
  delete from public.ff_push where id in (
    select id from public.ff_push where user_id = auth.uid() and endpoint <> 'fcm:' || p_token order by criado_em desc offset 9);
  insert into public.ff_push (user_id, endpoint, p256dh, auth, aparelho) values (auth.uid(), 'fcm:' || p_token, 'app', 'app', left(coalesce(p_aparelho, ''), 80))
  on conflict (endpoint) do update set user_id = excluded.user_id, aparelho = excluded.aparelho, criado_em = now();
end $$;
create or replace function public.ff_moto_push_app(p_codigo text, p_nome text, p_token text)
returns void language plpgsql volatile security definer set search_path = public as $$
declare v_loja uuid; v_cod text;
begin
  if auth.uid() is null then raise exception 'moto_login'; end if;
  v_loja := public.ff_loja_do_codigo(p_codigo);
  if v_loja is null then raise exception 'codigo_invalido'; end if;
  if coalesce(p_token, '') !~ '^[A-Za-z0-9_:-]+$' or length(p_token) not between 50 and 900 then raise exception 'aparelho_invalido'; end if;
  select codigo into v_cod from public.ff_entregador_acesso where loja_id = v_loja;
  insert into public.ff_push_moto (loja_id, codigo, ent_id, nome, endpoint, p256dh, auth)
  values (v_loja, v_cod, auth.uid()::text, left(trim(coalesce(p_nome, '')), 60), 'fcm:' || p_token, 'app', 'app')
  on conflict (endpoint) do update set loja_id = excluded.loja_id, codigo = excluded.codigo, ent_id = excluded.ent_id, nome = excluded.nome, criado_em = now();
end $$;
revoke all on function public.ff_push_app(text, text), public.ff_moto_push_app(text, text, text) from public, anon;
grant execute on function public.ff_push_app(text, text), public.ff_moto_push_app(text, text, text) to authenticated;

notify pgrst, 'reload schema';
