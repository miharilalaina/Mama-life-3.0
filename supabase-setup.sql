-- =====================================================================
--  MamaLife — configuration Supabase (à coller dans SQL Editor, puis « Run »)
-- =====================================================================

-- 1) CODES D'ACTIVATION (usage unique) ---------------------------------
create table if not exists public.activation_codes (
  code        text primary key,
  used        boolean     not null default false,
  used_at     timestamptz,
  device_id   text,
  note        text,
  created_at  timestamptz not null default now()
);

-- La table est verrouillée : personne ne peut la lire depuis l'application.
alter table public.activation_codes enable row level security;

-- Seule cette fonction peut consommer un code (atomique : 1 code = 1 seule activation).
create or replace function public.activate_code(p_code text, p_device text)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare n int;
begin
  update public.activation_codes
     set used = true, used_at = now(), device_id = left(p_device, 100)
   where code = upper(regexp_replace(p_code, '\s', '', 'g'))
     and used = false;
  get diagnostics n = row_count;
  return n = 1;
end;
$$;

revoke all on function public.activate_code(text, text) from public;
grant execute on function public.activate_code(text, text) to anon, authenticated;

-- 2) SAUVEGARDE EN LIGNE (une ligne par compte e-mail) ------------------
create table if not exists public.backups (
  user_id     uuid primary key references auth.users(id) on delete cascade,
  email       text,
  data        jsonb       not null,
  updated_at  timestamptz not null default now()
);

alter table public.backups enable row level security;

-- Droits d'accès à la table (nécessaires en plus des règles RLS ci-dessous)
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on public.backups to authenticated;

drop policy if exists "backups_select_own" on public.backups;
drop policy if exists "backups_insert_own" on public.backups;
drop policy if exists "backups_update_own" on public.backups;
drop policy if exists "backups_delete_own" on public.backups;

create policy "backups_select_own" on public.backups for select to authenticated
  using ((select auth.uid()) = user_id);
create policy "backups_insert_own" on public.backups for insert to authenticated
  with check ((select auth.uid()) = user_id);
create policy "backups_update_own" on public.backups for update to authenticated
  using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "backups_delete_own" on public.backups for delete to authenticated
  using ((select auth.uid()) = user_id);

-- 3) GÉNÉRER DES CODES D'ACTIVATION ------------------------------------
-- Exemple : 50 codes au format ML-XXXX-XXXX-XXXX
-- (relance autant de fois que nécessaire ; change le nombre dans generate_series)
insert into public.activation_codes (code)
select 'ML-' || upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4))
     || '-' || upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4))
     || '-' || upper(substr(md5(random()::text || clock_timestamp()::text), 1, 4))
from generate_series(1, 50)
on conflict (code) do nothing;

-- Pour voir les codes encore libres (à donner à tes clientes) :
--   select code from public.activation_codes where used = false order by created_at;
-- Pour voir les codes déjà utilisés :
--   select code, used_at, device_id from public.activation_codes where used order by used_at desc;
-- Pour ajouter un code précis :
--   insert into public.activation_codes (code, note) values ('ML-ABCD-1234-WXYZ', 'pour Mme Rakoto');
-- Pour remettre un code utilisé à disposition (ex. téléphone perdu) :
--   update public.activation_codes set used = false, used_at = null, device_id = null where code = 'ML-ABCD-1234-WXYZ';
