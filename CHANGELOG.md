# Changelog

## [0.1.1] - 2026-05-21

### Bug Fixes

#### `MainActivity.kt`
- Hapus param `kuserName` yang tidak ada di `HomeScreen`
- Rename `onProfile` → `onProfil` (sesuai nama param di `HomeScreen`)
- Hapus stub functions `EditProfilScreen`, `UbahPasswordScreen`, `TambahProdukScreen` yang berisi `TODO()` dan menyebabkan crash saat dibuka

#### `CheckoutScreen.kt`
- 4x rename `onChange` → `onValueChange` (param `SLTextField` yang benar)
- Hapus `singleLine` dan `minLines` yang belum ada di `SLTextField`

#### `LoginScreen.kt`
- 2x rename `onChange` → `onValueChange`
- Hapus `trailingIcon` yang belum ada di `SLTextField`

#### `Components.kt` — `SLTextField`
- Tambah param `singleLine: Boolean = true`
- Tambah param `minLines: Int = 1`
- Tambah param `trailingIcon: @Composable (() -> Unit)? = null`

#### `Components.kt` — `StarRow`
- Tambah fungsi `StarRow` yang hilang (dipakai di `ProdukDetailScreen` tapi tidak pernah didefinisikan → compile error)

#### `Components.kt` — `SLTopBar`
- Tambah `.statusBarsPadding()` pada Surface → konten tidak lagi nabrak status bar (jam, sinyal)

#### `Components.kt` — `SLBottomNav`
- Pindah `.navigationBarsPadding()` dari `NavigationBar` ke `Column` luar
- Set `windowInsets = WindowInsets(0)` pada `NavigationBar` → eliminasi double-count insets yang menyebabkan divider motong konten
- Tambah param `isLoggedIn: Boolean` → tombol `+` tersembunyi untuk guest (tidak login)
- Refactor semua `NavigationBarItem` pakai satu `navColors` bersama dengan `selectedTextColor` + `unselectedTextColor` → hilangkan gray pill indicator saat item dipencet
- Fix label "+Jual" → "Jual" (prefix `+` redundant)
- Naikkan height `NavigationBar` ke 72dp → label "Jual" tidak terpotong
- Ukuran circle tombol Jual: 46dp → 44dp, icon 24dp → 22dp

#### `OtherScreens.kt` — `TransaksiScreen` & `ProfilScreen`
- Tambah `isLoggedIn = Session.isLoggedIn` ke semua pemanggilan `SLBottomNav` → konsisten dengan perubahan param baru

### Improvements

#### `HomeScreen.kt`
- `UiState.Idle` sekarang menampilkan loading indicator (sebelumnya flash "0 produk")
- `UiState.Error` fallback ke `SampleData.produkList` → tetap ada konten meski API gagal
- Grid `GridCells.Fixed(2)` → `GridCells.Adaptive(minSize = 160.dp)` → fleksibel di berbagai ukuran layar
- Pass `isLoggedIn = Session.isLoggedIn` ke `SLBottomNav`

#### `MainViewModel.kt`
- `loadProduk`: tambah `.ifEmpty { SampleData.produkList }` → fallback saat DB Supabase kosong
- Tambah fungsi `tambahProduk()` → fetch `id_penjual` lalu insert produk ke Supabase

#### `SupabaseClient.kt`
- Tambah endpoint `getPenjualByUserId` → dipakai oleh `tambahProduk` di ViewModel

### New Features

#### `OtherScreens.kt` — Screen baru yang sebelumnya hanya stub
- **`EditProfilScreen`**: form edit Nama, No HP, Lokasi — auto-fill dari `Session`, panggil `vm.updateProfil()`
- **`UbahPasswordScreen`**: form ubah password dengan konfirmasi + toggle show/hide, panggil `vm.ubahPassword()`
- **`TambahProdukScreen`**: form tambah produk lengkap (nama, harga, kondisi chip, kategori dropdown, deskripsi), panggil `vm.tambahProduk()`
