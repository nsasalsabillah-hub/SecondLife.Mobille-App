-- ============================================================
--  MIGRATION: Tambah request_penjual + admin automation
--  Jalankan di: Supabase Dashboard → SQL Editor → New Query
-- ============================================================

-- ── 1. TABEL request_penjual ─────────────────────────────────
create table if not exists request_penjual (
  id_request  bigserial primary key,
  id_user     bigint      not null references users(id_user) on delete cascade,
  nama_toko   text        not null,
  foto_ktm    text,
  status      text        not null default 'menunggu',  -- menunggu | disetujui | ditolak
  catatan     text,                                      -- catatan penolakan dari admin
  created_at  timestamptz not null default now(),
  updated_at  timestamptz not null default now(),
  unique(id_user)  -- 1 user hanya bisa punya 1 request aktif
);

alter table request_penjual enable row level security;

-- Semua user login bisa insert request milik sendiri
create policy "req_penjual: insert sendiri" on request_penjual
  for insert with check (id_user::text = auth.uid()::text);

-- User bisa lihat request milik sendiri
create policy "req_penjual: baca sendiri" on request_penjual
  for select using (id_user::text = auth.uid()::text);

-- Service role (admin via anon key + header) bisa baca semua
create policy "req_penjual: admin baca semua" on request_penjual
  for select using (true);

create policy "req_penjual: admin update" on request_penjual
  for update using (true);

-- ── 2. FUNCTION: Auto-approve penjual ───────────────────────
-- Dipanggil saat admin PATCH request_penjual status = 'disetujui'
-- Otomatis: insert ke tabel penjual + update role user jadi 'penjual'
create or replace function fn_approve_penjual()
returns trigger language plpgsql security definer as $$
begin
  -- Hanya proses jika status berubah ke 'disetujui'
  if new.status = 'disetujui' and old.status != 'disetujui' then

    -- Insert ke tabel penjual (jika belum ada)
    insert into penjual (id_user, nama_toko, foto_ktm, status)
    values (new.id_user, new.nama_toko, new.foto_ktm, 'aktif')
    on conflict (id_user) do update
      set nama_toko = excluded.nama_toko,
          foto_ktm  = excluded.foto_ktm,
          status    = 'aktif';

    -- Update role user jadi 'penjual'
    update users
    set role = 'penjual'
    where id_user = new.id_user;

  end if;

  -- Jika ditolak, pastikan user tetap pembeli
  if new.status = 'ditolak' and old.status != 'ditolak' then
    update users set role = 'pembeli' where id_user = new.id_user;
  end if;

  new.updated_at = now();
  return new;
end;
$$;

create trigger trg_approve_penjual
before update on request_penjual
for each row execute function fn_approve_penjual();

-- ── 3. FUNCTION: Auto-timestamp updated_at ──────────────────
create trigger trg_req_penjual_updated
before update on request_penjual
for each row execute function set_updated_at();

-- ── 4. VIEW admin: semua request penjual dengan nama user ────
create or replace view v_request_penjual as
select
  rp.*,
  u.nama    as nama_user,
  u.email   as email_user,
  u.no_hp   as hp_user
from request_penjual rp
join users u on u.id_user = rp.id_user
order by rp.created_at desc;

-- ── 5. VIEW admin: semua users ───────────────────────────────
create or replace view v_admin_users as
select
  u.id_user, u.nama, u.email, u.no_hp, u.lokasi, u.role, u.created_at,
  p.id_penjual, p.nama_toko, p.status as status_toko
from users u
left join penjual p on p.id_user = u.id_user
order by u.created_at desc;
