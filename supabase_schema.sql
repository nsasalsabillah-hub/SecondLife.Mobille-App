-- ============================================================
--  SecondLife — Supabase SQL Schema
--  Jalankan di: Supabase Dashboard → SQL Editor → New Query
-- ============================================================

-- ── EXTENSIONS ───────────────────────────────────────────────
create extension if not exists "uuid-ossp";

-- ── ENUM TYPES ────────────────────────────────────────────────
create type kondisi_produk as enum ('Baru', 'Bekas');
create type status_produk  as enum ('tersedia', 'habis');
create type role_user      as enum ('admin', 'penjual', 'pembeli');
create type status_transaksi as enum (
  'menunggu_konfirmasi', 'dikonfirmasi', 'selesai', 'dibatalkan'
);
create type status_cod     as enum ('menunggu', 'disetujui', 'ditolak');
create type status_req_kat as enum ('menunggu', 'disetujui', 'ditolak');

-- ============================================================
-- TABEL: users
-- ============================================================
create table users (
  id_user     bigserial primary key,
  nama        text        not null,
  email       text        not null unique,
  password    text        not null,   -- bcrypt hash
  no_hp       text,
  lokasi      text,
  role        role_user   not null default 'pembeli',
  created_at  timestamptz not null default now()
);

-- Index untuk login cepat
create index idx_users_email on users(email);

-- ============================================================
-- TABEL: penjual  (profil tambahan untuk role penjual)
-- ============================================================
create table penjual (
  id_penjual  bigserial primary key,
  id_user     bigint      not null unique references users(id_user) on delete cascade,
  nama_toko   text,
  foto_ktm    text,                   -- path file KTM
  status      text        not null default 'aktif',   -- aktif | nonaktif
  created_at  timestamptz not null default now()
);

-- ============================================================
-- TABEL: kategori
-- ============================================================
create table kategori (
  id_kategori   bigserial primary key,
  nama_kategori text not null unique,
  created_at    timestamptz not null default now()
);

-- Data awal kategori
insert into kategori (nama_kategori) values
  ('Buku & Modul'),
  ('Elektronik'),
  ('Alat Tulis'),
  ('Pakaian'),
  ('Peralatan Rumah'),
  ('Olahraga'),
  ('Kendaraan');

-- ============================================================
-- TABEL: produk
-- ============================================================
create table produk (
  id_produk    bigserial primary key,
  id_penjual   bigint       not null references penjual(id_penjual) on delete cascade,
  id_kategori  bigint       not null references kategori(id_kategori),
  nama_produk  text         not null,
  harga        bigint       not null check (harga >= 0),
  kondisi      kondisi_produk not null default 'Bekas',
  status       status_produk  not null default 'tersedia',
  deskripsi    text,
  created_at   timestamptz  not null default now(),
  updated_at   timestamptz  not null default now()
);

create index idx_produk_kategori on produk(id_kategori);
create index idx_produk_status   on produk(status);
create index idx_produk_penjual  on produk(id_penjual);

-- ============================================================
-- TABEL: produk_foto
-- ============================================================
create table produk_foto (
  id_foto    bigserial primary key,
  id_produk  bigint not null references produk(id_produk) on delete cascade,
  foto       text   not null,          -- nama file / URL dari Supabase Storage
  urutan     int    not null default 1
);

create index idx_foto_produk on produk_foto(id_produk);

-- ============================================================
-- TABEL: transaksi
-- ============================================================
create table transaksi (
  id_transaksi bigserial primary key,
  id_pembeli   bigint           not null references users(id_user),
  id_penjual   bigint           not null references penjual(id_penjual),
  total_harga  bigint           not null,
  status       status_transaksi not null default 'menunggu_konfirmasi',
  created_at   timestamptz      not null default now(),
  updated_at   timestamptz      not null default now()
);

create index idx_trx_pembeli on transaksi(id_pembeli);
create index idx_trx_penjual on transaksi(id_penjual);

-- ============================================================
-- TABEL: detail_transaksi
-- ============================================================
create table detail_transaksi (
  id_detail      bigserial primary key,
  id_transaksi   bigint not null references transaksi(id_transaksi) on delete cascade,
  id_produk      bigint not null references produk(id_produk),
  qty            int    not null default 1,
  harga_satuan   bigint not null
);

-- ============================================================
-- TABEL: jadwal_cod
-- ============================================================
create table jadwal_cod (
  id_jadwal      bigserial primary key,
  id_transaksi   bigint     not null unique references transaksi(id_transaksi) on delete cascade,
  tanggal        date       not null,
  hari           text       not null,
  waktu          time       not null,
  lokasi_cod     text       not null,
  catatan        text,
  status         status_cod not null default 'menunggu',
  created_at     timestamptz not null default now()
);

-- ============================================================
-- TABEL: review
-- ============================================================
create table review (
  id_review        bigserial primary key,
  id_produk        bigint  not null references produk(id_produk) on delete cascade,
  id_user          bigint  not null references users(id_user),
  id_penjual       bigint  not null references penjual(id_penjual),
  rating           int     not null check (rating between 1 and 5),
  komentar         text    not null,
  balasan_penjual  text,
  created_at       timestamptz not null default now(),
  unique(id_user, id_produk)   -- 1 user hanya bisa review 1x per produk
);

create index idx_review_produk  on review(id_produk);
create index idx_review_penjual on review(id_penjual);

-- ============================================================
-- TABEL: request_kategori
-- ============================================================
create table request_kategori (
  id_request   bigserial primary key,
  id_user      bigint            not null references users(id_user),
  nama_kategori text             not null,
  alasan        text,
  status        status_req_kat   not null default 'menunggu',
  created_at    timestamptz      not null default now()
);

-- ============================================================
-- VIEWS (berguna untuk query di Android)
-- ============================================================

-- View produk lengkap (dengan nama penjual, kategori, foto utama, rating)
create or replace view v_produk as
select
  p.*,
  k.nama_kategori,
  u.nama        as nama_penjual,
  u.no_hp       as hp_penjual,
  u.lokasi      as lokasi_penjual,
  u.id_user     as id_user_penjual,
  pj.id_penjual as id_penjual_val,
  (select foto from produk_foto f where f.id_produk = p.id_produk order by f.urutan limit 1)
                as foto_utama,
  coalesce(round(avg(r.rating)::numeric, 1), 0)::float
                as avg_rating,
  count(r.id_review)::int
                as jml_review
from produk p
join kategori k  on k.id_kategori = p.id_kategori
join penjual pj  on pj.id_penjual = p.id_penjual
join users u     on u.id_user     = pj.id_user
left join review r on r.id_produk = p.id_produk
group by p.id_produk, k.nama_kategori, u.nama, u.no_hp, u.lokasi,
         u.id_user, pj.id_penjual;

-- View transaksi pembelian
create or replace view v_transaksi as
select
  t.*,
  p.nama_produk,
  p.id_produk,
  dt.qty,
  dt.harga_satuan,
  (select foto from produk_foto f where f.id_produk = p.id_produk order by f.urutan limit 1)
              as foto_produk,
  us.nama     as nama_penjual,
  ub.nama     as nama_pembeli,
  jc.tanggal  as cod_tanggal,
  jc.hari     as cod_hari,
  jc.waktu    as cod_waktu,
  jc.lokasi_cod as cod_lokasi,
  jc.catatan  as cod_catatan,
  jc.status   as cod_status
from transaksi t
join detail_transaksi dt on dt.id_transaksi = t.id_transaksi
join produk p            on p.id_produk     = dt.id_produk
join penjual pj          on pj.id_penjual   = t.id_penjual
join users us            on us.id_user      = pj.id_user
join users ub            on ub.id_user      = t.id_pembeli
left join jadwal_cod jc  on jc.id_transaksi = t.id_transaksi;

-- ============================================================
-- FUNCTIONS
-- ============================================================

-- Auto update updated_at
create or replace function set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger trg_produk_updated    before update on produk    for each row execute function set_updated_at();
create trigger trg_transaksi_updated before update on transaksi for each row execute function set_updated_at();

-- Update status produk jadi 'habis' saat transaksi dibuat
create or replace function fn_produk_habis()
returns trigger language plpgsql as $$
begin
  update produk set status = 'habis'
  where id_produk = new.id_produk;
  return new;
end;
$$;

create trigger trg_produk_habis
after insert on detail_transaksi
for each row execute function fn_produk_habis();

-- Kembalikan produk jadi 'tersedia' jika transaksi dibatalkan
create or replace function fn_produk_tersedia()
returns trigger language plpgsql as $$
begin
  if new.status = 'dibatalkan' and old.status != 'dibatalkan' then
    update produk p
    set status = 'tersedia'
    from detail_transaksi dt
    where dt.id_transaksi = new.id_transaksi
      and p.id_produk = dt.id_produk
      and p.status = 'habis';
  end if;
  return new;
end;
$$;

create trigger trg_produk_tersedia
after update on transaksi
for each row execute function fn_produk_tersedia();

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================

-- Aktifkan RLS
alter table users            enable row level security;
alter table penjual          enable row level security;
alter table produk           enable row level security;
alter table produk_foto      enable row level security;
alter table transaksi        enable row level security;
alter table detail_transaksi enable row level security;
alter table jadwal_cod       enable row level security;
alter table review           enable row level security;
alter table kategori         enable row level security;

-- ── USERS ─────────────────────────────────────────────────────
-- User bisa lihat semua nama (untuk tampilan penjual)
create policy "users: baca nama publik" on users
  for select using (true);
-- User hanya bisa update data diri sendiri
create policy "users: update diri sendiri" on users
  for update using (auth.uid()::text = id_user::text);

-- ── PRODUK (publik bisa baca) ─────────────────────────────────
create policy "produk: baca publik" on produk
  for select using (true);
create policy "produk: insert penjual" on produk
  for insert with check (
    exists (select 1 from penjual pj
            join users u on u.id_user = pj.id_user
            where u.id_user::text = auth.uid()::text
              and pj.id_penjual = produk.id_penjual)
  );
create policy "produk: update milik sendiri" on produk
  for update using (
    exists (select 1 from penjual pj
            join users u on u.id_user = pj.id_user
            where u.id_user::text = auth.uid()::text
              and pj.id_penjual = produk.id_penjual)
  );
create policy "produk: delete milik sendiri" on produk
  for delete using (
    exists (select 1 from penjual pj
            join users u on u.id_user = pj.id_user
            where u.id_user::text = auth.uid()::text
              and pj.id_penjual = produk.id_penjual)
  );

-- ── PRODUK FOTO ───────────────────────────────────────────────
create policy "foto: baca publik" on produk_foto
  for select using (true);
create policy "foto: insert penjual" on produk_foto
  for insert with check (
    exists (select 1 from produk p
            join penjual pj on pj.id_penjual = p.id_penjual
            join users u on u.id_user = pj.id_user
            where u.id_user::text = auth.uid()::text
              and p.id_produk = produk_foto.id_produk)
  );

-- ── KATEGORI (publik baca) ────────────────────────────────────
create policy "kategori: baca publik" on kategori
  for select using (true);

-- ── TRANSAKSI ─────────────────────────────────────────────────
create policy "transaksi: lihat milik sendiri" on transaksi
  for select using (
    id_pembeli::text = auth.uid()::text
    or exists (
      select 1 from penjual pj join users u on u.id_user = pj.id_user
      where u.id_user::text = auth.uid()::text
        and pj.id_penjual = transaksi.id_penjual
    )
  );
create policy "transaksi: insert pembeli" on transaksi
  for insert with check (id_pembeli::text = auth.uid()::text);
create policy "transaksi: update status" on transaksi
  for update using (
    id_pembeli::text = auth.uid()::text
    or exists (
      select 1 from penjual pj join users u on u.id_user = pj.id_user
      where u.id_user::text = auth.uid()::text
        and pj.id_penjual = transaksi.id_penjual
    )
  );

-- ── REVIEW ────────────────────────────────────────────────────
create policy "review: baca publik" on review
  for select using (true);
create policy "review: insert pembeli" on review
  for insert with check (id_user::text = auth.uid()::text);

-- ── JADWAL COD ────────────────────────────────────────────────
create policy "jadwal: lihat terkait" on jadwal_cod
  for select using (
    exists (select 1 from transaksi t
            where t.id_transaksi = jadwal_cod.id_transaksi
              and (t.id_pembeli::text = auth.uid()::text
                   or exists (select 1 from penjual pj join users u on u.id_user = pj.id_user
                              where u.id_user::text = auth.uid()::text
                                and pj.id_penjual = t.id_penjual)))
  );
create policy "jadwal: insert pembeli" on jadwal_cod
  for insert with check (
    exists (select 1 from transaksi t
            where t.id_transaksi = jadwal_cod.id_transaksi
              and t.id_pembeli::text = auth.uid()::text)
  );

-- ============================================================
-- STORAGE BUCKETS (jalankan di Dashboard → Storage)
-- ============================================================
-- Buat bucket: "produk-foto" (public)
-- Buat bucket: "ktm-foto"    (private)
--
-- insert into storage.buckets (id, name, public) values
--   ('produk-foto', 'produk-foto', true),
--   ('ktm-foto',    'ktm-foto',    false);
