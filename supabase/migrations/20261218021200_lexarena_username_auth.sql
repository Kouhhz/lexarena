create schema if not exists extensions;
create extension if not exists pgcrypto with schema extensions;

create table if not exists public.lexarena_accounts (
  id uuid primary key default gen_random_uuid(),
  username text not null,
  username_normalized text not null unique,
  password_hash text not null,
  xp integer not null default 0,
  premium boolean not null default false,
  league integer not null default 0,
  current_streak integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.lexarena_account_states (
  account_id uuid primary key references public.lexarena_accounts (id) on delete cascade,
  state jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

create table if not exists public.lexarena_account_sessions (
  token_hash bytea primary key,
  account_id uuid not null references public.lexarena_accounts (id) on delete cascade,
  expires_at timestamptz not null,
  last_seen_at timestamptz not null default now()
);

create index if not exists lexarena_account_sessions_account_id_idx
  on public.lexarena_account_sessions (account_id);

create table if not exists public.lexarena_login_attempts (
  username_normalized text primary key,
  failure_count integer not null default 0,
  window_started_at timestamptz not null default now(),
  locked_until timestamptz
);

create table if not exists public.lexarena_login_ip_limits (
  client_hash text primary key,
  attempt_count integer not null default 0,
  window_started_at timestamptz not null default now()
);

create table if not exists public.lexarena_signup_limits (
  client_hash text primary key,
  account_count integer not null default 0,
  window_started_at timestamptz not null default now()
);

alter table public.lexarena_accounts enable row level security;
alter table public.lexarena_account_states enable row level security;
alter table public.lexarena_account_sessions enable row level security;
alter table public.lexarena_login_attempts enable row level security;
alter table public.lexarena_login_ip_limits enable row level security;
alter table public.lexarena_signup_limits enable row level security;

revoke all on public.lexarena_accounts, public.lexarena_account_states,
  public.lexarena_account_sessions, public.lexarena_login_attempts,
  public.lexarena_login_ip_limits, public.lexarena_signup_limits
  from public, anon, authenticated;
grant all on public.lexarena_accounts, public.lexarena_account_states,
  public.lexarena_account_sessions, public.lexarena_login_attempts,
  public.lexarena_login_ip_limits, public.lexarena_signup_limits
  to service_role;

create or replace function public.lexarena_register(p_username text, p_password text, p_client_hash text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_username text := btrim(coalesce(p_username, ''));
  v_normalized text := lower(btrim(coalesce(p_username, '')));
  v_account_id uuid;
  v_token text;
  v_account_count integer;
  v_window_started_at timestamptz;
begin
  if char_length(v_normalized) not between 3 and 20
     or v_normalized !~ '^[a-z0-9_]+$' then
    return jsonb_build_object('ok', false, 'code', 'username_invalid',
      'message', 'Usa de 3 a 20 caracteres: letras sin tilde, números o guiones bajos.');
  end if;
  if p_password is null or char_length(p_password) < 8
     or octet_length(convert_to(p_password, 'UTF8')) > 72 then
    return jsonb_build_object('ok', false, 'code', 'password_invalid',
      'message', 'La contraseña debe tener al menos 8 caracteres.');
  end if;
  if p_client_hash is null or p_client_hash !~ '^[a-f0-9]{64}$' then
    return jsonb_build_object('ok', false, 'code', 'request_invalid',
      'message', 'No pudimos validar esta solicitud. Inténtalo otra vez.');
  end if;

  delete from public.lexarena_signup_limits
    where window_started_at < pg_catalog.now() - interval '1 day';
  insert into public.lexarena_signup_limits (client_hash)
  values (p_client_hash)
  on conflict (client_hash) do nothing;
  select account_count, window_started_at
    into v_account_count, v_window_started_at
    from public.lexarena_signup_limits
    where client_hash = p_client_hash
    for update;
  if v_window_started_at < pg_catalog.now() - interval '1 hour' then
    v_account_count := 0;
    v_window_started_at := pg_catalog.now();
  end if;
  if v_account_count >= 50 then
    return jsonb_build_object('ok', false, 'code', 'rate_limited',
      'message', 'Se crearon varias cuentas desde esta conexión. Espera una hora y vuelve a probar.');
  end if;

  begin
    insert into public.lexarena_accounts (username, username_normalized, password_hash)
    values (v_username, v_normalized, extensions.crypt(p_password, extensions.gen_salt('bf', 12)))
    returning id into v_account_id;
  exception when unique_violation then
    return jsonb_build_object('ok', false, 'code', 'username_taken',
      'message', 'Ese usuario ya está en uso. Prueba con otro.');
  end;

  update public.lexarena_signup_limits
    set account_count = v_account_count + 1,
        window_started_at = v_window_started_at
    where client_hash = p_client_hash;
  insert into public.lexarena_account_states (account_id) values (v_account_id);
  delete from public.lexarena_account_sessions where expires_at <= pg_catalog.now();
  v_token := encode(extensions.gen_random_bytes(32), 'hex');
  insert into public.lexarena_account_sessions (token_hash, account_id, expires_at)
  values (extensions.digest(convert_to(v_token, 'UTF8'), 'sha256'), v_account_id, pg_catalog.now() + interval '30 days');

  return jsonb_build_object('ok', true, 'token', v_token,
    'user', jsonb_build_object('id', v_account_id, 'username', v_username));
end;
$function$;

create or replace function public.lexarena_login(p_username text, p_password text, p_client_hash text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_normalized text := lower(btrim(coalesce(p_username, '')));
  v_password_hash text;
  v_account_id uuid;
  v_username text;
  v_token text;
  v_failures integer;
  v_window_started_at timestamptz;
  v_locked_until timestamptz;
  v_ip_attempts integer;
  v_ip_window_started_at timestamptz;
begin
  if char_length(v_normalized) not between 3 and 20
     or v_normalized !~ '^[a-z0-9_]+$'
     or p_password is null
     or octet_length(convert_to(coalesce(p_password, ''), 'UTF8')) > 72
     or p_client_hash is null
     or p_client_hash !~ '^[a-f0-9]{64}$' then
    return jsonb_build_object('ok', false, 'code', 'invalid_credentials',
      'message', 'El usuario o la contraseña no coinciden.');
  end if;

  delete from public.lexarena_login_attempts
    where window_started_at < pg_catalog.now() - interval '1 day';
  delete from public.lexarena_login_ip_limits
    where window_started_at < pg_catalog.now() - interval '1 day';
  insert into public.lexarena_login_ip_limits (client_hash)
  values (p_client_hash)
  on conflict (client_hash) do nothing;
  select attempt_count, window_started_at
    into v_ip_attempts, v_ip_window_started_at
    from public.lexarena_login_ip_limits
    where client_hash = p_client_hash
    for update;
  if v_ip_window_started_at < pg_catalog.now() - interval '15 minutes' then
    v_ip_attempts := 0;
    v_ip_window_started_at := pg_catalog.now();
  end if;
  if v_ip_attempts >= 60 then
    return jsonb_build_object('ok', false, 'code', 'rate_limited',
      'message', 'Hubo varios intentos desde esta conexión. Espera 15 minutos y vuelve a probar.');
  end if;
  update public.lexarena_login_ip_limits
    set attempt_count = v_ip_attempts + 1,
        window_started_at = v_ip_window_started_at
    where client_hash = p_client_hash;

  insert into public.lexarena_login_attempts (username_normalized)
  values (v_normalized)
  on conflict (username_normalized) do nothing;

  select failure_count, window_started_at, locked_until
    into v_failures, v_window_started_at, v_locked_until
    from public.lexarena_login_attempts
    where username_normalized = v_normalized
    for update;

  if v_locked_until > pg_catalog.now() then
    return jsonb_build_object('ok', false, 'code', 'rate_limited',
      'message', 'Hubo varios intentos. Espera 15 minutos y vuelve a probar.');
  end if;

  select id, username, password_hash
    into v_account_id, v_username, v_password_hash
    from public.lexarena_accounts
    where username_normalized = v_normalized;

  if v_password_hash is null then
    perform extensions.crypt(p_password, extensions.gen_salt('bf', 12));
  end if;

  if v_password_hash is null or extensions.crypt(p_password, v_password_hash) <> v_password_hash then
    if v_window_started_at < pg_catalog.now() - interval '15 minutes' then
      v_failures := 1;
      v_window_started_at := pg_catalog.now();
    else
      v_failures := v_failures + 1;
    end if;
    update public.lexarena_login_attempts
      set failure_count = v_failures,
          window_started_at = v_window_started_at,
          locked_until = case when v_failures >= 5 then pg_catalog.now() + interval '15 minutes' else null end
      where username_normalized = v_normalized;
    if v_failures >= 5 then
      return jsonb_build_object('ok', false, 'code', 'rate_limited',
        'message', 'Hubo varios intentos. Espera 15 minutos y vuelve a probar.');
    end if;
    return jsonb_build_object('ok', false, 'code', 'invalid_credentials',
      'message', 'El usuario o la contraseña no coinciden.');
  end if;

  update public.lexarena_login_attempts
    set failure_count = 0, window_started_at = pg_catalog.now(), locked_until = null
    where username_normalized = v_normalized;
  delete from public.lexarena_account_sessions where expires_at <= pg_catalog.now();
  v_token := encode(extensions.gen_random_bytes(32), 'hex');
  insert into public.lexarena_account_sessions (token_hash, account_id, expires_at)
  values (extensions.digest(convert_to(v_token, 'UTF8'), 'sha256'), v_account_id, pg_catalog.now() + interval '30 days');

  return jsonb_build_object('ok', true, 'token', v_token,
    'user', jsonb_build_object('id', v_account_id, 'username', v_username));
end;
$function$;

create or replace function public.lexarena_get_account(p_token text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_account_id uuid;
  v_username text;
  v_state jsonb;
begin
  if p_token is null or p_token !~ '^[a-f0-9]{64}$' then
    return jsonb_build_object('ok', false, 'code', 'session_invalid',
      'message', 'Tu sesión terminó. Vuelve a entrar para continuar.');
  end if;

  select a.id, a.username, s.state
    into v_account_id, v_username, v_state
    from public.lexarena_account_sessions sess
    join public.lexarena_accounts a on a.id = sess.account_id
    left join public.lexarena_account_states s on s.account_id = a.id
    where sess.token_hash = extensions.digest(convert_to(p_token, 'UTF8'), 'sha256')
      and sess.expires_at > pg_catalog.now();

  if v_account_id is null then
    return jsonb_build_object('ok', false, 'code', 'session_invalid',
      'message', 'Tu sesión terminó. Vuelve a entrar para continuar.');
  end if;

  update public.lexarena_account_sessions
    set last_seen_at = pg_catalog.now()
    where token_hash = extensions.digest(convert_to(p_token, 'UTF8'), 'sha256');

  return jsonb_build_object('ok', true,
    'user', jsonb_build_object('id', v_account_id, 'username', v_username),
    'state', coalesce(v_state, '{}'::jsonb));
end;
$function$;

create or replace function public.lexarena_save_state(p_token text, p_state jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_account_id uuid;
begin
  if p_token is null or p_token !~ '^[a-f0-9]{64}$' then
    return jsonb_build_object('ok', false, 'code', 'session_invalid',
      'message', 'Tu sesión terminó. Vuelve a entrar para continuar.');
  end if;
  if p_state is null or jsonb_typeof(p_state) <> 'object' then
    return jsonb_build_object('ok', false, 'code', 'state_invalid',
      'message', 'No pudimos guardar este avance. Inténtalo de nuevo.');
  end if;

  select account_id into v_account_id
    from public.lexarena_account_sessions
    where token_hash = extensions.digest(convert_to(p_token, 'UTF8'), 'sha256')
      and expires_at > pg_catalog.now();
  if v_account_id is null then
    return jsonb_build_object('ok', false, 'code', 'session_invalid',
      'message', 'Tu sesión terminó. Vuelve a entrar para continuar.');
  end if;

  insert into public.lexarena_account_states (account_id, state, updated_at)
  values (v_account_id, p_state, pg_catalog.now())
  on conflict (account_id) do update
    set state = excluded.state, updated_at = excluded.updated_at;

  update public.lexarena_accounts
    set xp = greatest(0, coalesce((p_state->>'xp')::integer, 0)),
        league = greatest(0, least(3, coalesce((p_state->>'lg')::integer, 0))),
        current_streak = greatest(0, coalesce((p_state->>'streak')::integer, 0))
    where id = v_account_id;

  update public.lexarena_account_sessions
    set last_seen_at = pg_catalog.now()
    where token_hash = extensions.digest(convert_to(p_token, 'UTF8'), 'sha256');

  return jsonb_build_object('ok', true);
end;
$function$;

create or replace function public.lexarena_logout(p_token text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
begin
  if p_token is not null and p_token ~ '^[a-f0-9]{64}$' then
    delete from public.lexarena_account_sessions
      where token_hash = extensions.digest(convert_to(p_token, 'UTF8'), 'sha256');
  end if;
  return jsonb_build_object('ok', true);
end;
$function$;

create or replace function public.lexarena_get_leaderboard()
returns jsonb
language sql
security definer
set search_path = ''
as $function$
  select coalesce(
    jsonb_agg(
      jsonb_build_object(
        'id', id,
        'display_name', username,
        'xp', xp,
        'premium', premium,
        'league', league,
        'current_streak', current_streak
      ) order by xp desc, created_at
    ),
    '[]'::jsonb
  )
  from (
    select id, username, xp, premium, league, current_streak, created_at
      from public.lexarena_accounts
      order by xp desc, created_at
      limit 100
  ) ranked;
$function$;

revoke all on function public.lexarena_register(text, text, text) from public, anon, authenticated;
revoke all on function public.lexarena_login(text, text, text) from public, anon, authenticated;
revoke all on function public.lexarena_get_account(text) from public, anon, authenticated;
revoke all on function public.lexarena_save_state(text, jsonb) from public, anon, authenticated;
revoke all on function public.lexarena_logout(text) from public, anon, authenticated;
revoke all on function public.lexarena_get_leaderboard() from public, anon, authenticated;

grant execute on function public.lexarena_register(text, text, text) to service_role;
grant execute on function public.lexarena_login(text, text, text) to service_role;
grant execute on function public.lexarena_get_account(text) to service_role;
grant execute on function public.lexarena_save_state(text, jsonb) to service_role;
grant execute on function public.lexarena_logout(text) to service_role;
grant execute on function public.lexarena_get_leaderboard() to service_role;
