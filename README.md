# SecondLife — Android App + Supabase

Aplikasi Android Jetpack Compose untuk platform jual beli sesama mahasiswa,
terhubung ke **Supabase** sebagai backend database.

---

## 🚀 Setup Supabase (Wajib Dilakukan Dulu!)

### 1. Buat Project Supabase
- Buka https://supabase.com → **New Project**
- Isi nama project: `secondlife`
- Pilih region terdekat (Singapore)
- Catat **Project URL** dan **anon key**

### 2. Jalankan SQL Schema
- Buka **SQL Editor** di Supabase Dashboard
- Copy-paste isi file `supabase_schema.sql`
- Klik **Run** → semua tabel & view otomatis dibuat

### 3. Buat Storage Bucket
- Buka **Storage** → **New Bucket**
- Nama: `produk-foto` → centang **Public**
- Nama: `ktm-foto` → biarkan Private

### 4. Isi Konfigurasi di Android
Buka file:
```
app/src/main/java/com/secondlife/app/data/repository/SupabaseClient.kt
```
Ganti 2 baris ini:
```kotlin
const val SUPABASE_URL     = "https://XXXXXXXXXXXX.supabase.co"   // ← Project URL kamu
const val SUPABASE_ANON_KEY = "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.XXXX"  // ← anon key kamu
```

URL dan key ada di: **Supabase Dashboard → Settings → API**

---

## 🛠 Cara Buka di Android Studio

1. Extract ZIP → buka **Android Studio Hedgehog** atau lebih baru
2. **File → Open** → pilih folder `SecondLifeApp`
3. Tunggu Gradle sync (butuh internet ~2-3 menit)
4. Isi Supabase config (langkah 4 di atas)
5. **Run ▶** ke emulator atau HP (min Android 7.0)

---

## 📁 Struktur Project

```
SecondLifeApp/
├── supabase_schema.sql              ← SQL untuk Supabase
├── app/src/main/java/com/secondlife/app/
│   ├── MainActivity.kt              ← Entry point + NavHost
│   ├── navigation/Navigation.kt     ← Route definitions
│   ├── data/
│   │   ├── model/Models.kt          ← Data classes
│   │   └── repository/
│   │       ├── SupabaseClient.kt    ← Retrofit + API interface ⭐
│   │       └── SampleData.kt        ← Fallback data (offline)
│   ├── viewmodel/MainViewModel.kt   ← State + Supabase calls ⭐
│   └── ui/
│       ├── theme/Theme.kt           ← Warna, font, shape
│       ├── components/Components.kt ← Reusable composables
│       └── screens/
│           ├── SplashScreen.kt
│           ├── LoginScreen.kt
│           ├── RegisterScreen.kt
│           ├── HomeScreen.kt
│           ├── ProdukDetailScreen.kt
│           ├── CheckoutScreen.kt
│           └── OtherScreens.kt      ← Transaksi, Profil, TambahProduk
```

---

## 🗄️ Struktur Database Supabase

| Tabel             | Fungsi                              |
|-------------------|-------------------------------------|
| `users`           | Data akun pengguna                  |
| `penjual`         | Profil tambahan penjual + KTM       |
| `kategori`        | Kategori produk                     |
| `produk`          | Data produk                         |
| `produk_foto`     | Foto-foto produk                    |
| `transaksi`       | Header transaksi                    |
| `detail_transaksi`| Item per transaksi                  |
| `jadwal_cod`      | Jadwal COD (tanggal, waktu, lokasi) |
| `review`          | Ulasan pembeli                      |
| `request_kategori`| Request kategori baru dari user     |

**Views** (sudah dibuat otomatis di SQL):
- `v_produk` — produk lengkap dengan penjual, foto, rating
- `v_transaksi` — transaksi lengkap dengan detail COD

---

## ✅ Fitur

- [x] Splash screen animasi
- [x] Login / Register (via Supabase Auth)
- [x] Beranda: grid produk, filter, search, sort
- [x] Detail produk + galeri foto + review
- [x] Checkout COD (form jadwal lengkap)
- [x] Preview pesan WhatsApp otomatis
- [x] Riwayat transaksi
- [x] Profil pengguna
- [x] Form tambah produk (untuk penjual)
- [x] Row Level Security (data aman per user)

---

## 🔌 Cara Kerja Koneksi ke Supabase

```
Android App
    ↓ Retrofit HTTP
Supabase REST API  (https://xxx.supabase.co/rest/v1/v_produk)
    ↓
PostgreSQL Database
```

Autentikasi pakai **Supabase Auth** (JWT token disimpan di `Session` object).
Setiap request yang butuh login menyertakan header `Authorization: Bearer <token>`.

---

## ⚠️ Catatan Penting

- Jika Supabase belum dikonfigurasi, app tetap jalan pakai **SampleData** (data dummy)
- Untuk production: simpan token di **EncryptedSharedPreferences**, bukan memory
- Upload foto produk: implementasi upload ke **Supabase Storage** belum selesai (placeholder)
