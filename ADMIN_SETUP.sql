-- ================================================================
-- SECONDLIFE — ADMIN SETUP SQL
-- Jalankan SEKALI di Supabase SQL Editor (Table Editor → SQL)
-- ================================================================

-- ── 1. Tabel request_penjual ────────────────────────────────────
-- Status: "pending" | "approved" | "rejected"
CREATE TABLE IF NOT EXISTS request_penjual (
    id_request  SERIAL PRIMARY KEY,
    id_user     INT  NOT NULL REFERENCES users(id_user) ON DELETE CASCADE,
    nama_toko   VARCHAR(255) NOT NULL,
    foto_ktm    TEXT    DEFAULT '',
    status      VARCHAR(20) NOT NULL DEFAULT 'pending',  -- pending | approved | rejected
    catatan     TEXT    DEFAULT '',
    created_at  TIMESTAMPTZ DEFAULT NOW(),
    updated_at  TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT  request_penjual_id_user_unique UNIQUE (id_user)  -- 1 user 1 request
);

-- ── 2. View untuk admin (gabung nama user) ──────────────────────
CREATE OR REPLACE VIEW v_request_penjual AS
SELECT
    r.id_request,
    r.id_user,
    u.nama        AS nama_user,
    u.email       AS email_user,
    u.no_hp       AS hp_user,
    r.nama_toko,
    r.foto_ktm,
    r.status,
    r.catatan,
    r.created_at
FROM  request_penjual r
JOIN  users u ON u.id_user = r.id_user
ORDER BY r.created_at DESC;

-- ── 3. View untuk admin: semua users + info toko ────────────────
CREATE OR REPLACE VIEW v_admin_users AS
SELECT
    u.id_user,
    u.nama,
    u.email,
    u.no_hp,
    u.lokasi,
    u.role,
    u.created_at,
    p.id_penjual,
    p.nama_toko,
    p.status AS status_toko
FROM  users u
LEFT JOIN penjual p ON p.id_user = u.id_user
ORDER BY u.created_at DESC;

-- ── 4. Stored Proc: approve_penjual ────────────────────────────
-- Saat admin approve → otomatis:
--   a) insert ke tabel penjual
--   b) update role users → "penjual"
--   c) update request → "approved"
-- Android tinggal panggil: POST /rest/v1/rpc/approve_penjual
CREATE OR REPLACE FUNCTION approve_penjual(p_id_request INT)
RETURNS VOID AS $$
DECLARE
    v_id_user   INT;
    v_nama_toko TEXT;
    v_foto_ktm  TEXT;
BEGIN
    SELECT id_user, nama_toko, foto_ktm
      INTO v_id_user, v_nama_toko, v_foto_ktm
      FROM request_penjual
     WHERE id_request = p_id_request;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Request tidak ditemukan: %', p_id_request;
    END IF;

    -- Insert ke tabel penjual (skip kalau sudah ada)
    INSERT INTO penjual (id_user, nama_toko, foto_ktm, status)
    VALUES (v_id_user, v_nama_toko, COALESCE(v_foto_ktm, ''), 'aktif')
    ON CONFLICT (id_user) DO NOTHING;

    -- Update role user → "penjual"
    UPDATE users
       SET role = 'penjual'
     WHERE id_user = v_id_user;

    -- Update request → "approved"
    UPDATE request_penjual
       SET status     = 'approved',
           updated_at = NOW()
     WHERE id_request = p_id_request;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ── 5. Stored Proc: reject_penjual ─────────────────────────────
-- Saat admin tolak → update status "rejected" + simpan catatan
-- Android tinggal panggil: POST /rest/v1/rpc/reject_penjual
CREATE OR REPLACE FUNCTION reject_penjual(p_id_request INT, p_catatan TEXT DEFAULT '')
RETURNS VOID AS $$
BEGIN
    UPDATE request_penjual
       SET status     = 'rejected',
           catatan    = p_catatan,
           updated_at = NOW()
     WHERE id_request = p_id_request;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- ── 6. Grant akses ──────────────────────────────────────────────
GRANT EXECUTE ON FUNCTION approve_penjual(INT)       TO anon, authenticated;
GRANT EXECUTE ON FUNCTION reject_penjual(INT, TEXT)  TO anon, authenticated;
GRANT SELECT  ON v_request_penjual                   TO anon, authenticated;
GRANT SELECT  ON v_admin_users                       TO anon, authenticated;
GRANT INSERT  ON request_penjual                     TO anon, authenticated;

-- ── 7. Pastikan tabel penjual punya UNIQUE(id_user) ─────────────
-- Uncomment kalau belum ada:
-- ALTER TABLE penjual ADD CONSTRAINT penjual_id_user_unique UNIQUE (id_user);

-- ================================================================
-- SELESAI. Cek di Table Editor → request_penjual sudah ada.
-- ================================================================
