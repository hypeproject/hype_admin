# PRD — hype_admin

**Status:** Draft v1 · **Tanggal:** 2026-12-05 · **Base:** fork `dolu_tool` v4.8.0 (LGPL-3.0)

---

## 1. Ringkasan

`hype_admin` adalah admin menu FiveM yang dibangun di atas base `dolu_tool`. Base-nya adalah **developer tool** (object spawner, interior editor, noclip, world editor). PRD ini menambahkan lapisan **admin & moderation** di atasnya sehingga satu resource melayani dua peran:

- **Developer tools** — tab yang sudah ada, dipertahankan, dipindah ke grup terpisah.
- **Admin tools** — baru: player management, moderation, ban system, report workflow, audit log.

### Masalah yang diselesaikan

Server perlu admin menu yang: (a) tidak bergantung pada satu framework, (b) semua aksi divalidasi server-side (base saat ini mempercayai client untuk hampir semua hal), (c) punya jejak audit, dan (d) UI-nya satu pintu dengan dev tool yang sudah dipakai staff.

### Prinsip desain

1. **Server-authoritative.** Tidak ada aksi admin yang dieksekusi hanya karena client memintanya. Permission dicek ulang di server pada setiap callback.
2. **Framework-agnostic.** Semua akses ke data pemain (nama karakter, job, uang, inventory) lewat satu bridge layer.
3. **Setiap aksi tercatat.** Tidak ada aksi destruktif tanpa baris log.
4. **Fail closed.** Permission default = tidak punya akses. `Config.usePermission = false` dihapus sebagai opsi default.

---

## 2. Keputusan yang sudah diambil

| Topik | Keputusan |
|---|---|
| Framework | Multi-framework adapter (auto-detect ESX / QBCore / Qbox / standalone) |
| Storage | oxmysql + schema SQL |
| Permission | ACE group ke rank mapping di `config/server.lua` (granular per-aksi, tanpa DB) |
| Scope v1 | Player mgmt + moderation, ban system + riwayat, report workflow, logging + anti-cheat feed |
| Struktur config | Folder `config/` dengan tiga file per sisi, `shared.lua`, `client.lua`, `server.lua`. Masing-masing modul `return { ... }` yang dipanggil `require`, bukan global. Lihat 6.4 |

---

## 3. Non-goals (v1)

- Bukan anti-cheat. Modul "anti-cheat feed" hanya **mengumpulkan signal dan melaporkan**; tidak melakukan kick/ban otomatis, tidak melakukan deteksi client-side yang bisa dipalsukan.
- Tidak ada panel web eksternal / appeal site. Discord webhook sebagai jembatan notifikasi saja.
- Tidak ada Discord bot (slash command) di v1.
- Tidak ada sistem jail / prison.
- Tidak mengelola permission dari dalam game (rank didefinisikan di `config.lua`, sesuai keputusan).
- Tidak menyentuh ulang modul dev tool yang sudah jalan, kecuali untuk permission gating dan rebrand.

---

## 4. Persona & use case

| Persona | Rank | Kebutuhan utama |
|---|---|---|
| Trial Moderator | `trial` | Lihat player list, spectate, jawab report, kick, warn. Tidak bisa ban. |
| Moderator | `mod` | + Ban sementara (durasi dibatasi), mute, teleport pemain, lihat riwayat punishment. |
| Admin | `admin` | + Ban permanen, unban, revive/heal, set job/money, akses dev tool, lihat semua log. |
| Developer | `dev` | Full dev tool (interior, object, world), tidak butuh moderation. |
| Owner | `owner` | Semua, termasuk lihat log aksi admin lain & statistik staff. |

**Use case utama:**

1. UC-01 — Staff buka menu, cari pemain by nama/ID, lihat info, spectate, keluar spectate.
2. UC-02 — Staff terima report, claim, teleport ke pelapor, chat, resolve dengan catatan.
3. UC-03 — Staff ban pemain 7 hari dengan alasan + link bukti; pemain yang di-ban mencoba join dan ditolak dengan pesan berisi sisa waktu & ID ban.
4. UC-04 — Owner mencari riwayat pemain by identifier (walau offline), melihat 3 warn + 1 ban lampau.
5. UC-05 — Admin melihat feed signal mencurigakan (spawn entity massal), screenshot pemain, memutuskan aksi.

---

## 5. Kondisi base saat ini (hasil audit)

**Yang bisa dipakai langsung:**

- NUI stack: React 19 + Mantine 9 + jotai + react-router (`web/src/`). Pola `fetchNui` / `useNuiEvent` sudah rapi.
- `Menu.onTabOpen(tab, handler)` di `client/menu.lua` — hook refresh data per tab. Modul admin tinggal mendaftar.
- Keybind system sendiri (`client/keybinds.lua`) dengan rebind runtime + KVP persistence, mendukung kombo.
- Lokalisasi: `locales/*.json` (15 bahasa, 176 key) di-load sekali di `shared/init.lua` dan dikirim ke NUI lewat callback `loadLocale`.
- Pola data: `lib.callback.register` membaca `shared/data/*.json`.
- `instructionalButtons.lua`, `controls.lua`, `noclip.lua`, `target.lua` — reusable untuk spectate/freecam admin.

**Yang harus diperbaiki sebelum fitur admin ditambah:**

| # | Temuan | Dampak | Aksi |
|---|---|---|---|
| D-1 | `Config.usePermission = false` default, dan ACE check hanya ada **satu**: callback `isAllowed` yang dipanggil dari client | Siapa pun bisa trigger event/callback resource ini | Ganti dengan middleware permission server-side per aksi |
| D-2 | `server/version.lua` memanggil GitHub repo `dolutattoo/hype_admin` | Update check palsu / 404 | Hapus atau arahkan ke repo sendiri |
| D-3 | Branding hardcoded: title "Dolu Tool", `DoluLogo.tsx`, link `dolu-mods.com` & Discord Dolu, CSS prefix `.dolu-menu-*`, plate `~DOLU~` | Produk terlihat seperti fork mentah | Rebrand di P0 |
| D-4 | `locations.json` ditulis ulang via `SaveResourceFile` tanpa lock | Race condition kalau 2 admin edit bersamaan | Pindah ke DB atau tambah serialize guard |
| D-5 | LGPL-3.0 | Turunan wajib tetap LGPL-3.0, menyertakan LICENSE + atribusi `dolu_tool` | Simpan LICENSE, tambah kredit di README & UI |
| D-6 | `config.lua` dimuat sebagai `shared_scripts`, jadi seluruh isinya diunduh ke setiap client | Hari ini nama ACE group staff sudah terbaca client. Begitu PRD ini menambah webhook, threshold watchdog, dan appeal URL ke file yang sama, semuanya ikut bocor | Pecah ke folder `config/` per sisi, lihat 6.4 |

---

## 6. Arsitektur

### 6.1 Struktur file target

```
config/
  shared.lua                    # require 'config.shared' - nilai yang dibutuhkan dua sisi, di files{}
  client.lua                    # require 'config.client' - keybind, kamera, HUD, preferensi UI, di files{}
  server.lua                    # require 'config.server' - ranks, moderation, logging, watchdog, tidak dideklarasi
sql/
  001_init.sql                  # schema awal
  002_*.sql                     # migrasi berikutnya
shared/
  init.lua                      # existing
  permissions.lua               # daftar node permission + resolver wildcard
server/
  main.lua                      # existing (dev tool data)
  db.lua                        # bootstrap oxmysql, jalankan migrasi, prepared queries
  permission.lua                # resolve rank dari ACE, cache per src, middleware
  bridge/
    init.lua                    # auto-detect + dispatch
    esx.lua  qbcore.lua  qbox.lua  standalone.lua
  modules/
    players.lua                 # player list, info, aksi non-destruktif
    moderation.lua              # kick, ban, unban, warn, mute
    bans.lua                    # ban check on connect, cache, resolve identifier
    reports.lua                 # report CRUD + chat
    logs.lua                    # audit log + query
    watchdog.lua                # anti-cheat signal feed
    webhook.lua                 # Discord embed sender (queue + rate limit)
    screenshot.lua              # wrapper screenshot-basic (opsional)
client/
  ... existing ...
  modules/
    players.lua                 # terima player list, render blip/marker
    spectate.lua                # kamera spectate + HUD
    adminself.lua               # godmode, invisible, infinite ammo, superjump
    reports.lua                 # /report command + notifikasi staff
web/src/
  atoms/   players.ts  bans.ts  reports.ts  logs.ts  session.ts
  layouts/menu/views/
    players/  punishments/  reports/  logs/  watchdog/
```

### 6.2 Framework bridge

Satu interface, empat implementasi. Bridge dipilih sekali saat resource start (`GetResourceState` berurutan: `qbx_core`, `qb-core`, `es_extended`, standalone).

```lua
---@class BridgePlayer
--- identifier  string   license:xxxxx (canonical key, selalu ada)
--- source      number
--- name        string   nama Steam/RP
--- charName    string?  nama karakter (nil di standalone)
--- job         { name, label, grade, gradeLabel }?
--- gang        { name, label }?
--- money       { cash, bank }?
--- framework   esx | qbcore | qbox | standalone

Bridge.getPlayer(src)                             --> BridgePlayer?
Bridge.getPlayers()                               --> BridgePlayer[]
Bridge.setJob(src, name, grade)                   --> boolean, err?
Bridge.setGang(src, name, grade)                  --> boolean, err?
Bridge.adjustMoney(src, account, amount, reason)  --> boolean, err?
Bridge.getInventory(src)                          --> item[]  (ox_inventory kalau ada)
Bridge.giveItem(src, item, count, metadata)       --> boolean, err?
Bridge.revive(src)                                --> boolean
Bridge.capabilities()                             --> { job=true, money=true, inventory=false, ... }
```

`Bridge.capabilities()` dikirim ke NUI saat menu dibuka. **Tombol yang tidak didukung framework aktif tidak dirender** — bukan dirender lalu error.

### 6.3 Permission model

Node permission berbentuk `domain.action`, wildcard didukung (`player.*`, `*`).

```lua
-- config/server.lua, potongan. File ini mengembalikan tabel berisi `ranks` dan key lain (lihat 11).
local ranks = {
    {
        name = 'trial',
        label = 'Trial Moderator',
        aces = { 'group.trialmod' },
        permissions = {
            'player.list', 'player.info', 'player.spectate',
            'moderation.kick', 'moderation.warn',
            'report.view', 'report.claim', 'report.reply',
        },
        limits = { banMaxDuration = 0 }  -- 0 = tidak boleh ban
    },
    {
        name = 'mod',
        label = 'Moderator',
        aces = { 'group.mod' },
        inherits = 'trial',
        permissions = {
            'player.teleport', 'player.bring', 'player.freeze',
            'moderation.ban', 'moderation.mute', 'moderation.history',
            'player.screenshot',
        },
        limits = { banMaxDuration = 604800 }  -- maks 7 hari
    },
    {
        name = 'admin', label = 'Admin', aces = { 'group.admin' }, inherits = 'mod',
        permissions = { 'player.*', 'moderation.*', 'dev.*', 'log.view' },
        limits = { banMaxDuration = -1 }  -- -1 = permanen diizinkan
    },
    {
        name = 'dev', label = 'Developer', aces = { 'qbcore.dev', 'group.dev' },
        permissions = { 'dev.*', 'player.list', 'player.teleport' }
    },
    {
        name = 'owner', label = 'Owner', aces = { 'group.owner' },
        permissions = { '*' }, limits = { banMaxDuration = -1 }
    },
}
```

Aturan:

- Resolve rank dilakukan **di server** saat pemain connect dan di-cache per source; invalidate saat `playerDropped` dan saat command refresh permission.
- Satu pemain bisa cocok beberapa rank, permission di-union, `limits` ambil yang paling permisif.
- Semua handler aksi dibungkus helper:
  ```lua
  Perm.handler('moderation.ban', function(src, data, rank) ... end)
  ```
  Helper ini: cek permission, validasi payload, eksekusi, tulis log. Handler tanpa pembungkus ini tidak boleh ada.
- **Hirarki staff:** aksi moderation terhadap pemain dengan rank setara atau lebih tinggi ditolak (`moderation.immune` untuk override).
- Client **tidak pernah** mengirim "saya admin". NUI hanya menerima daftar permission efektif untuk keperluan render; server tidak pernah mempercayainya.

### 6.4 Pemisahan config client dan server

Aturan boundary-nya satu kalimat. File yang dideklarasi di `fxmanifest.lua` akan diunduh ke setiap client, file yang tidak dideklarasi hanya bisa dibaca server, jadi config dipecah per sisi dan tiap file dimuat lewat `require`, bukan global.

| File | Dipanggil | Deklarasi di `fxmanifest.lua` | Isi |
|---|---|---|---|
| `config/shared.lua` | `require 'config.shared'` | `files{}` | Hanya nilai yang dibutuhkan kedua sisi. Saat ini cuma `language`, dipakai `shared/init.lua` untuk memuat locale. |
| `config/client.lua` | `require 'config.client'` | `files{}` | Keybind default, `favoriteVehicle`, `customVehiclePlate`, noclip & kamera, HUD spectate, preferensi UI. |
| `config/server.lua` | `require 'config.server'` | tidak dideklarasi sama sekali | `ranks` (ACE mapping), `framework`, `moderation`, `reports`, `logging` termasuk webhook, `watchdog`, retensi log. |

Baris terakhir itu inti keamanannya. Yang menjaga `config/server.lua` bukan nama variabelnya, tapi fakta bahwa file itu tidak pernah dikirim ke client. Server membaca file di folder resource-nya langsung, client hanya punya file yang dideklarasi manifest.

Rahasia tidak masuk file config sama sekali. URL webhook, token, dan API key disimpan sebagai convar lewat `set` di cfg yang tidak masuk git, lalu dibaca `GetConvar` di server. Alasannya dua. Pertama, file config ada di folder resource, jadi satu kesalahan `files{}` membocorkannya, sedangkan convar tidak pernah ada di folder resource. Kedua, convar tidak tertimpa saat resource di-update. Nama convar-nya `hype_admin:webhook:<kategori>`.

```cfg
set hype_admin:webhook:moderation "https://discord.com/api/webhooks/..."
set hype_admin:webhook:dev ""
set hype_admin:webhook:report ""
set hype_admin:webhook:watchdog ""
```

Isi tabel di atas diambil dari pembacaan nyata di repo, bukan perkiraan (measured, hasil grep seluruh `Config.<key>`):

- `Config.language` dibaca `shared/init.lua:26`, berjalan di dua sisi, jadi shared.
- Keempat keybind dibaca hanya `client/keybinds.lua`, `favoriteVehicle` dan `customVehiclePlate` hanya `client/modules/vehicles.lua`. Semuanya client.
- `Config.permission` dibaca hanya `server/main.lua`. Server.

Tiga alasan kenapa ini soal keamanan, bukan kerapian:

- Webhook Discord. Kalau `logging.webhooks` ada di sisi shared, setiap pemain bisa membaca URL-nya dari file resource yang sudah diunduh ke mesinnya, lalu spam atau membanjiri channel staff. URL webhook tidak bisa dibatasi per pemakai, satu kebocoran berarti ganti webhook.
- Threshold watchdog. Nilai yang terbaca client memberi tahu cheater batas aman persisnya, misalnya 30 entity per menit, sehingga deteksi tinggal dihindari.
- Peta rank ke ACE group. Nama group staff tidak perlu diketahui client sama sekali.

Ada satu penyederhanaan ikutan di kode. Hari ini `client/target.lua:5` dan `client/keybinds.lua:120` membaca `Config.usePermission` untuk memutuskan apakah perlu bertanya ke server. Setelah pemisahan ini client tidak lagi memegang config permission apa pun. Client selalu memanggil server dan server yang memutuskan, jadi dua pembacaan itu hilang dan policy tinggal di satu sisi.

Wiring `fxmanifest.lua`. Dengan `require`, file config tidak masuk blok `*_scripts` sama sekali, jadi tidak ada lagi urusan urutan muat antara config dan konsumennya.

```lua
files {
    'config/shared.lua',
    'config/client.lua',
    'web/build/index.html',
    'web/build/**/*',
    'locales/*.json',
}

shared_scripts {
    '@ox_lib/init.lua',
    'shared/init.lua',
    'shared/permissions.lua',
}

client_scripts {
    'client/main.lua',
    -- ...
}

server_scripts {
    'server/db.lua',
    'server/permission.lua',
    -- ...
}
```

`config/server.lua` tidak muncul di blok mana pun. Itu bukan kelalaian, itu mekanismenya.

Pemanggilan di konsumennya, nama modul pakai titik dan tanpa ekstensi:

```lua
-- shared/init.lua
local config = require 'config.shared'

-- client/keybinds.lua
local config = require 'config.client'

-- server/permission.lua
local config = require 'config.server'
```

Prasyarat pola ini sudah dipenuhi base. `lua54 'yes'`, `use_experimental_fxv2_oal 'yes'`, dan `'@ox_lib/init.lua'` di `shared_scripts` ketiganya sudah ada di `fxmanifest.lua` sekarang, jadi tidak ada dependency baru.

Guard, dijalankan sebelum commit dan di CI. Tiga grep, bukan review manual tiap kali ada key config baru:

1. `config.server` tidak pernah di-require dari `client/**`, `shared/**`, atau `web/**`.
2. `config/server.lua` tidak muncul di `fxmanifest.lua` sama sekali.
3. `config/shared.lua` dan `config/client.lua` hanya muncul di blok `files`, tidak pernah di blok `*_scripts`.

Guard nomor 2 adalah yang load-bearing. Nomor 1 dan 3 menangkap kesalahan yang lebih umum, yaitu orang menambah file config ke `shared_scripts` supaya "gampang diakses".

Pola ini diambil dari qbx_core 1.24.1, diverifikasi dengan membaca manifest dan kodenya (measured):

- `fxmanifest.lua` qbx_core mendeklarasi `'config/client.lua'` dan `'config/shared.lua'` di blok `files{}`, dan keduanya tidak ada di blok `*_scripts` mana pun.
- String `config/server` tidak muncul sama sekali di manifest itu.
- `client/main.lua` qbx_core memanggil `local mapText = require 'config.client'.pauseMapText`, jadi bentuk pemanggilannya `require` biasa dengan nama bertitik, dan modulnya mengembalikan tabel.

Satu hal yang belum saya uji sendiri (unverified). Saya belum menjalankan cek in-game bahwa client gagal memuat file yang tidak dideklarasi manifest. Dasar klaim itu baru dua, yaitu layout qbx_core di atas dan cara FiveM mengirim file resource ke client. Karena itu P0 punya box verifikasi tersendiri untuk ini, bukan asumsi, lihat 13 dan acceptance criteria 10.

Alternatif yang ditolak adalah tiga global per sisi, `Config`, `ClientConfig`, `ServerConfig`. Boundary-nya cuma konvensi nama, jadi satu key yang salah taruh langsung bocor dan hanya guard grep yang menahannya. Dengan `require`, manifest yang menahan, dan grep tinggal jadi lapis kedua.

Biayanya ada dan sebaiknya disebut terang. Resource ini memakai global di tempat lain (`Shared`, `Client`, `Server`, `Utils`, `Menu`), jadi config jadi satu-satunya bagian bergaya modul. Pembaca baru akan melihat dua gaya dalam satu resource. Itu diterima karena yang ditukar adalah jaminan struktural untuk data paling sensitif di resource ini, dan P0 bisa memindahkan modul lain ke gaya yang sama nanti kalau memang terbukti enak.

---

## 7. Data model (oxmysql)

Migrasi dijalankan otomatis saat start (`server/db.lua` membaca `sql/*.sql` berurutan, mencatat di tabel `hype_admin_migrations`).

Identifier kanonik = **license**. Identifier lain disimpan untuk deteksi ban evasion.

```sql
CREATE TABLE IF NOT EXISTS hype_admin_bans (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  license       VARCHAR(64)  NOT NULL,
  discord       VARCHAR(32)  NULL,
  steam         VARCHAR(32)  NULL,
  ip            VARCHAR(45)  NULL,
  tokens        JSON         NULL,
  player_name   VARCHAR(96)  NOT NULL,
  reason        VARCHAR(512) NOT NULL,
  evidence      VARCHAR(512) NULL,
  admin_license VARCHAR(64)  NOT NULL,
  admin_name    VARCHAR(96)  NOT NULL,
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expires_at    TIMESTAMP    NULL,
  active        TINYINT(1)   NOT NULL DEFAULT 1,
  unban_license VARCHAR(64)  NULL,
  unban_name    VARCHAR(96)  NULL,
  unban_reason  VARCHAR(512) NULL,
  unbanned_at   TIMESTAMP    NULL,
  INDEX idx_license_active (license, active),
  INDEX idx_discord (discord),
  INDEX idx_expires (expires_at)
);

CREATE TABLE IF NOT EXISTS hype_admin_punishments (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  type          ENUM('warn','mute','kick') NOT NULL,
  license       VARCHAR(64)  NOT NULL,
  player_name   VARCHAR(96)  NOT NULL,
  reason        VARCHAR(512) NOT NULL,
  admin_license VARCHAR(64)  NOT NULL,
  admin_name    VARCHAR(96)  NOT NULL,
  expires_at    TIMESTAMP    NULL,
  acknowledged  TINYINT(1)   NOT NULL DEFAULT 0,
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_license_type (license, type)
);

CREATE TABLE IF NOT EXISTS hype_admin_logs (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  category       VARCHAR(32)  NOT NULL,
  action         VARCHAR(64)  NOT NULL,
  admin_license  VARCHAR(64)  NULL,
  admin_name     VARCHAR(96)  NULL,
  target_license VARCHAR(64)  NULL,
  target_name    VARCHAR(96)  NULL,
  detail         JSON         NULL,
  coords         VARCHAR(64)  NULL,
  created_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_created (created_at),
  INDEX idx_admin (admin_license),
  INDEX idx_category_action (category, action)
);

CREATE TABLE IF NOT EXISTS hype_admin_reports (
  id                 INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  reporter_license   VARCHAR(64)   NOT NULL,
  reporter_name      VARCHAR(96)   NOT NULL,
  target_license     VARCHAR(64)   NULL,
  category           VARCHAR(32)   NOT NULL,
  message            VARCHAR(1024) NOT NULL,
  coords             VARCHAR(64)   NULL,
  status             ENUM('open','claimed','resolved','closed') NOT NULL DEFAULT 'open',
  claimed_by_license VARCHAR(64)   NULL,
  claimed_by_name    VARCHAR(96)   NULL,
  claimed_at         TIMESTAMP     NULL,
  resolution         VARCHAR(1024) NULL,
  created_at         TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at         TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_status (status)
);

CREATE TABLE IF NOT EXISTS hype_admin_report_messages (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  report_id      INT UNSIGNED  NOT NULL,
  sender_license VARCHAR(64)   NOT NULL,
  sender_name    VARCHAR(96)   NOT NULL,
  is_staff       TINYINT(1)    NOT NULL DEFAULT 0,
  message        VARCHAR(1024) NOT NULL,
  created_at     TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_report (report_id),
  CONSTRAINT fk_report FOREIGN KEY (report_id)
    REFERENCES hype_admin_reports(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS hype_admin_notes (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  license       VARCHAR(64)   NOT NULL,
  note          VARCHAR(1024) NOT NULL,
  admin_license VARCHAR(64)   NOT NULL,
  admin_name    VARCHAR(96)   NOT NULL,
  created_at    TIMESTAMP     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_license (license)
);
```

**Retensi:** `hype_admin_logs` dibersihkan otomatis setelah `logging.retentionDays` (`config/server.lua`, default 30) lewat task harian. Bans & punishments tidak pernah dihapus otomatis.

---

## 8. Spesifikasi fitur

### F1 — Players (tab baru, default tab untuk staff)

| ID | Fitur | Permission | Detail |
|---|---|---|---|
| F1.1 | Player list | `player.list` | Tabel: server ID, nama, nama karakter, job, ping, distance. Search (nama/ID/identifier), sort, virtualized list (target 128–256 slot tanpa lag). Refresh push dari server tiap 5s **hanya saat tab Players aktif**, plus event instan pada join/drop. |
| F1.2 | Player info panel | `player.info` | Identifier (license/discord/steam/IP), health/armor, koordinat, vehicle saat ini, job/gang/money (bridge-gated), jumlah warn & ban lampau, staff notes. Tombol copy per identifier. |
| F1.3 | Teleport | `player.teleport` | Goto, Bring, Return (kembalikan ke posisi sebelum di-bring, posisi disimpan server-side per target). |
| F1.4 | Spectate | `player.spectate` | Kamera mengikuti target, admin invisible + frozen + collision off. HUD overlay: nama, health, armor, weapon, speed. Auto-exit kalau target drop. Reuse kamera `noclip.lua`. |
| F1.5 | Freeze / Unfreeze | `player.freeze` | State disimpan server-side supaya tidak hilang saat admin keluar menu. |
| F1.6 | Heal / Revive / Armor | `player.heal` | Lewat `Bridge.revive`, fallback native. |
| F1.7 | Give item / weapon | `player.giveitem` | ox_inventory kalau ada, kalau tidak native weapon. Reuse logic `giveWeaponToPlayer` yang sudah ada. |
| F1.8 | Set job / gang / money | `player.setjob`, `player.setmoney` | Hanya muncul kalau `Bridge.capabilities()` mendukung. Money wajib isi alasan, masuk log. |
| F1.9 | Screenshot | `player.screenshot` | Dependency opsional `screenshot-basic`. Hasil dikirim ke webhook, bukan ditampilkan di NUI (hindari base64 besar di CEF). |
| F1.10 | Staff notes | `player.notes` | Tambah/lihat note per license, termasuk pemain offline. |

### F2 — Moderation

| ID | Fitur | Permission | Detail |
|---|---|---|---|
| F2.1 | Kick | `moderation.kick` | Alasan wajib (min 4 karakter). Log + webhook. |
| F2.2 | Ban (online) | `moderation.ban` | Form: durasi (preset 1h/1d/3d/7d/30d/permanen + custom), alasan wajib, link bukti opsional. Durasi divalidasi terhadap `rank.limits.banMaxDuration`; permintaan melebihi limit **ditolak di server**, bukan cuma disembunyikan di UI. Snapshot semua identifier + tokens. |
| F2.3 | Ban (offline) | `moderation.ban` | Cari pemain by license/discord/nama dari tabel log & punishment, ban tanpa pemain online. |
| F2.4 | Ban enforcement | — | `playerConnecting` dengan `deferrals`: cek license, lalu discord, lalu tokens. Pesan tolak berisi ID ban, alasan, sisa waktu, kontak appeal (`moderation.appealUrl` di `config/server.lua`). Cache ban aktif di memori, invalidate saat ban/unban. |
| F2.5 | Unban | `moderation.unban` | Wajib alasan. Set `active = 0`, isi kolom unban_*. Riwayat tetap tersimpan. |
| F2.6 | Warn | `moderation.warn` | Pemain menerima dialog `ox_lib` yang harus di-acknowledge. `moderation.warnThreshold` (`config/server.lua`) warn aktif memunculkan **saran** kick/ban ke staff, bukan aksi otomatis. |
| F2.7 | Mute | `moderation.mute` | Durasi + alasan. Blokir chat & voice (`pma-voice` kalau terdeteksi). Persist di DB, re-apply saat rejoin. |
| F2.8 | Riwayat & pencarian | `moderation.history` | Tab Punishments: pencarian global by nama/license/discord/ID ban. Timeline per pemain (warn/mute/kick/ban/unban) dengan admin pelaku. |

### F3 — Reports

| ID | Fitur | Permission | Detail |
|---|---|---|---|
| F3.1 | `/report` pemain | semua pemain | Dialog `ox_lib`: kategori + pesan. Cooldown `reports.cooldown` (`config/server.lua`, default 60s), maks 3 report open per pemain. |
| F3.2 | Antrian report | `report.view` | List: status, umur, pelapor, kategori, snippet. Badge jumlah report open di nav icon. |
| F3.3 | Claim / unclaim | `report.claim` | Satu report satu staff. Claim oleh staff lain ditolak kecuali `report.override`. |
| F3.4 | Chat report | `report.reply` | Pesan dua arah staff ↔ pelapor, tersimpan di `report_messages`. Pelapor melihat balasan lewat notifikasi `ox_lib`. |
| F3.5 | Aksi cepat | `player.teleport` | Teleport ke pelapor / bring pelapor langsung dari kartu report. |
| F3.6 | Resolve / close | `report.resolve` | Wajib catatan resolusi. Webhook ringkasan. |
| F3.7 | Statistik staff | `report.stats` | Report di-handle per staff (7/30 hari), rata-rata waktu respon. Query agregat, bukan tabel baru. |

### F4 — Logging & webhook

| ID | Fitur | Detail |
|---|---|---|
| F4.1 | Audit log | Semua aksi admin masuk `hype_admin_logs`, termasuk aksi **dev tool** (spawn vehicle, spawn object, set weather/time, teleport) — ini yang paling sering disalahgunakan staff. |
| F4.2 | Log viewer | Tab Logs: filter kategori/admin/target/rentang waktu, paginasi server-side 50 baris. Permission `log.view`, `log.viewAll` untuk melihat log admin lain. |
| F4.3 | Discord webhook | URL per kategori dibaca dari convar `hype_admin:webhook:<kategori>` di server, tidak pernah dari file resource, sesuai 6.4. Embed konsisten: judul aksi, pelaku, target, detail, timestamp. |
| F4.4 | Queue & rate limit | Webhook dikirim lewat queue dengan batching, maks 5 request / 2s, retry maks 3x dengan backoff, lalu drop + warn. Webhook gagal **tidak boleh** memblokir aksi admin. |

### F5 — Watchdog (anti-cheat signal feed)

Server-side only, **log & notify saja**. Setiap detektor bisa dimatikan per item di config.

| ID | Signal | Sumber |
|---|---|---|
| F5.1 | Explosion mencurigakan | `explosionEvent` — tipe terlarang / rate per pemain |
| F5.2 | Spawn entity massal | `entityCreating` — rate per pemain melebihi threshold |
| F5.3 | Teleport tidak wajar | Delta posisi per detik di luar batas (whitelist saat pemain noclip/spectate resmi) |
| F5.4 | Event spam | Frekuensi event per pemain, hanya untuk event yang didaftarkan di config |
| F5.5 | Feed UI | Tab Watchdog: feed realtime + tombol langsung ke player info / screenshot / moderation |

Catatan jujur: ini bukan pengganti anti-cheat. False positive diharapkan, itu sebabnya tidak ada aksi otomatis.

### F6 — Self tools (admin)

`admin.self.*` — godmode, invisible, infinite ammo, super jump, fast run, no-ragdoll, fix/clean vehicle sendiri. Semua state di-reset saat `playerDropped` dan `onResourceStop`, dan tercatat di log.

### F7 — Dev tools (existing)

Tab yang sudah ada (world, interior, object, locations, ped, vehicle, weapon, audio) dipertahankan, dengan dua perubahan:

1. Setiap aksi yang punya efek server (spawn vehicle/ped/object, set weather/time global) dipindah ke jalur server-authoritative + permission `dev.*` + log.
2. Dikelompokkan di nav sebagai grup "Developer", terpisah dari grup "Admin".

---

## 9. UI / NUI

### 9.1 Navigasi

Nav kiri dibagi dua grup dengan separator:

```
ADMIN                 DEVELOPER
  Players  (badge)      World
  Punishments           Interior
  Reports  (badge)      Objects
  Logs                  Locations
  Watchdog (badge)      Peds
  Self                  Vehicles
                        Weapons
                        Audio
                      ---------
                        Settings
```

Icon tab yang tidak dimiliki rank saat ini **tidak dirender**.

### 9.2 Aturan UI

- Tetap pakai Mantine 9 + `customTheme` yang ada. Perhatikan catatan di `web/src/theme/index.ts`: CEF FiveM tidak mendukung `color-mix` — jangan pakai CSS yang tidak didukung CEF lama.
- List panjang (players, logs, punishments) wajib virtualized + paginasi server-side. Payload NUI per pesan ditargetkan di bawah 64 KB.
- Setiap aksi destruktif (ban, kick, unban, mass action) lewat modal konfirmasi yang menampilkan nama target + alasan yang diisi.
- Field alasan: wajib, min 4 karakter, maks 512, di-trim dan divalidasi ulang di server.
- Semua string baru masuk `locales/en.json` dan `locales/id.json` (baru). Tidak ada string hardcoded di komponen.

### 9.3 Session payload

Saat menu dibuka, server mengirim satu kali:

```ts
type AdminSession = {
  rank: { name: string, label: string }
  permissions: string[]                  // untuk render saja
  limits: { banMaxDuration: number }
  capabilities: Record<string, boolean>  // dari Bridge
  counts: { openReports: number, watchdogUnread: number }
}
```

---

## 10. Kontrak API

Semua lewat `lib.callback` (request/response) atau `TriggerClientEvent` (push). Penamaan: `hype_admin:<domain>:<action>`.

**Callback (client ke server):**

```
hype_admin:session:get                 -> AdminSession
hype_admin:players:list                -> PlayerListRow[]
hype_admin:players:info      { id }    -> PlayerInfo
hype_admin:players:action    { id, action, payload }          -> { ok, err? }
hype_admin:moderation:ban    { id|license, duration, reason, evidence } -> { ok, banId?, err? }
hype_admin:moderation:unban  { banId, reason }                -> { ok, err? }
hype_admin:moderation:history { query, page }                 -> { rows, total }
hype_admin:reports:list      { status, page }                 -> { rows, total }
hype_admin:reports:claim     { id }                           -> { ok, err? }
hype_admin:reports:reply     { id, message }                  -> { ok, err? }
hype_admin:reports:resolve   { id, resolution }               -> { ok, err? }
hype_admin:logs:query        { filters, page }                -> { rows, total }
```

**Push (server ke client):**

```
hype_admin:players:update     delta list
hype_admin:reports:new        report baru (ke semua staff dengan report.view)
hype_admin:reports:message    pesan baru di report
hype_admin:watchdog:signal    signal baru
hype_admin:punished           ke target: warn dialog / mute notice
```

**Aturan:**

- Tidak ada `RegisterNetEvent` yang mengeksekusi aksi admin tanpa permission check di baris pertama handler.
- Payload divalidasi dengan skema (tipe, panjang, range) sebelum dipakai. ID target divalidasi sebagai source aktif.
- Rate limit per source per aksi (default 10 aksi / 5s; ban & kick 3 / 5s). Pelanggaran dicatat sebagai signal `watchdog`.

---

## 11. Konfigurasi

Tiga modul sesuai pembagian di 6.4. Tiap file mengembalikan satu tabel dan tidak menyentuh global apa pun. Nilai di bawah adalah default.

### config/shared.lua

```lua
return {
    language = 'id',
}
```

### config/client.lua

```lua
return {
    -- Keybind default. Semuanya rebindable in-game dari tab Settings, kombo
    -- didukung (contoh 'ALT+F3'), override disimpan di KVP per pemain.
    keybinds = {
        openMenu = 'F3',
        toggleNoclip = 'F11',
        teleportMarker = 'F10',
        goback = '',
    },

    favoriteVehicle = 'adder',
    customVehiclePlate = '',

    spectate = {
        showHud = true,
        exitKey = 'BACKSPACE',
    },
}
```

`keybinds` sengaja bersarang dengan key yang sama seperti field `name` di tabel `ACTIONS` (`client/keybinds.lua:227`). Dengan begitu `ACTIONS` tidak perlu lagi field `default` dan cukup membaca `config.keybinds[action.name]`. Menambah aksi bindable baru jadi satu tempat edit, bukan dua. Base sekarang mengulang konvensi nama `Config.<aksi>Key` di dua file.

### config/server.lua

```lua
local ranks = { ... }                    -- lihat 6.3

return {
    framework = 'auto',                  -- auto | esx | qbcore | qbox | standalone
    ranks = ranks,

    moderation = {
        appealUrl = 'https://discord.gg/xxxx',
        banIdPrefix = 'HYPE',            -- format ID ban yang ditunjukkan ke pemain, HYPE-00142
        warnThreshold = 3,
        checkTokens = true,
        reasonMinLength = 4,
    },

    reports = {
        cooldown = 60,
        maxOpenPerPlayer = 3,
        categories = { 'player', 'bug', 'question', 'other' },
    },

    logging = {
        retentionDays = 30,
        logDevActions = true,
        -- URL webhook tidak di sini, ada di convar hype_admin:webhook:<kategori>, lihat 6.4
    },

    watchdog = {
        enabled = true,
        explosion    = { enabled = true, maxPerMinute = 5 },
        entitySpawn  = { enabled = true, maxPerMinute = 30 },
        teleport     = { enabled = true, maxDistancePerSecond = 150.0 },
    },
}
```

`Config.usePermission` dan `Config.permission` dari base dihapus. Kalau tidak ada rank yang cocok, pemain tidak punya akses apa pun.

Config server divalidasi sekali di `server/db.lua` atau modul bootstrap setara, sebelum modul lain memakainya, sesuai **Boundary Discipline**. Rank tanpa `aces`, webhook yang bukan URL Discord, dan `banMaxDuration` yang bukan angka ditolak dengan pesan yang menyebut key-nya, lalu resource berhenti. Modul di dalam sistem membaca nilainya tanpa nil check berulang.

Validator ini juga yang menutup satu celah khas gaya modul. Karena `require` mengembalikan tabel biasa, salah tulis key tidak error, cuma `nil`. Jadi validator memeriksa key yang wajib ada, bukan hanya tipe nilainya, dan menolak key yang tidak dikenal supaya typo seperti `moderatoin` ketangkap saat start, bukan saat ada admin nge-ban.

---

## 12. Dependency

| Resource | Status | Dipakai untuk |
|---|---|---|
| `ox_lib` | wajib (sudah) | callback, notify, dialog, cache, ACE helper |
| `oxmysql` | wajib (baru) | semua persistensi |
| `screenshot-basic` | opsional | F1.9 |
| `ox_inventory` | opsional (sudah terdeteksi) | inventory & give item |
| `pma-voice` | opsional | mute voice |

Semua dependency opsional dideteksi lewat `GetResourceState`; fitur terkait disembunyikan kalau tidak ada.

---

## 13. Milestone

| Fase | Isi | Selesai bila |
|---|---|---|
| **P0 — Fondasi** | Pecah `config.lua` jadi tiga modul `require` di folder `config/` + wiring `fxmanifest.lua` + guard (D-6), rebrand (D-2, D-3), hapus external version check, `server/db.lua` + migration runner, `shared/permissions.lua`, `server/permission.lua` + `Perm.handler`, validator config server saat start, bridge skeleton + standalone impl, tab gating di nav, locale `id.json` | Resource start bersih tanpa error, tabel terbuat, rank resolve benar untuk 5 rank uji, dev tool masih berfungsi penuh, ketiga grep guard 6.4 bersih, dan cek in-game membuktikan client tidak bisa memuat `config/server.lua` |
| **P1 — Players & moderation** | F1 lengkap, F2.1/F2.2/F2.4/F2.5/F2.6, F6 | Staff bisa cari pemain, spectate, kick, ban; pemain yang di-ban benar-benar ditolak saat join dengan pesan yang benar |
| **P2 — Riwayat & offline** | F2.3, F2.7, F2.8, F1.10 | Pencarian by identifier mengembalikan riwayat lengkap termasuk pemain offline; mute bertahan setelah rejoin |
| **P3 — Reports** | F3 lengkap | Alur UC-02 jalan end-to-end termasuk chat dua arah |
| **P4 — Logging & watchdog** | F4, F5, log untuk aksi dev tool | Semua aksi di P1–P3 muncul di log viewer & webhook; feed watchdog menampilkan signal pada uji buatan |
| **P5 — Bridge lengkap & polish** | ESX/QBCore/Qbox impl, capability gating, lokalisasi penuh, README + docs | Resource jalan tanpa perubahan kode di server ESX dan QBCore |

Bridge ESX/QBCore sengaja ditaruh di P5: P1–P4 bisa diselesaikan penuh di atas standalone bridge, dan capability gating memastikan UI tidak pecah.

---

## 14. Acceptance criteria (lintas fase)

1. **Keamanan:** memanggil callback/event admin apa pun dari client tanpa rank menghasilkan penolakan + baris log, bukan eksekusi. Diuji dengan script uji yang memanggil setiap endpoint.
2. **Limit dihormati server-side:** rank `mod` mengirim permintaan ban permanen, ditolak.
3. **Hirarki:** `mod` tidak bisa kick/ban `admin`.
4. **Audit:** setiap aksi di F1–F3 dan aksi dev tool menghasilkan tepat satu baris log dengan pelaku, target, dan detail yang benar.
5. **Performa:** menu dibuka pada server 128 pemain, player list tampil di bawah 500 ms, tidak ada script error, resource di bawah 0.05 ms di client saat menu tertutup.
6. **Degradasi:** oxmysql mati, resource tetap start, tab yang butuh DB menampilkan state error yang jelas, dev tool tetap jalan.
7. **Webhook mati:** aksi admin tetap berhasil; kegagalan webhook hanya muncul di console.
8. **Lokalisasi:** tidak ada string Inggris hardcoded di komponen baru; `id.json` lengkap.
9. **Lisensi:** LICENSE LGPL-3.0 tetap ada, kredit `dolu_tool` tercantum di README dan UI.
10. **Config server tidak bocor:** tidak ada nilai dari `config/server.lua` yang bisa dibaca client. Diuji dua lapis. Pertama ketiga grep guard di 6.4. Kedua, cek in-game dari console client, `LoadResourceFile('hype_admin', 'config/server.lua')` mengembalikan nil dan `require 'config.server'` gagal. Lapis kedua ini yang membuktikan klaim boundary-nya, jadi tidak boleh dilewat di P0.

---

## 15. Risiko

| Risiko | Mitigasi |
|---|---|
| Base mempercayai client di banyak tempat, lubang permission tertinggal setelah fitur admin masuk | Audit menyeluruh semua `RegisterNUICallback` dan `RegisterNetEvent` di P0, bungkus semua lewat `Perm.handler` |
| Ban evasion lewat ganti akun | Simpan tokens + discord + IP, cek berlapis saat connect. Tetap tidak 100% |
| Bridge berbeda-beda, perilaku tidak konsisten antar framework | `Bridge.capabilities()` + UI gating, uji manual di ESX & QBCore sebelum P5 ditutup |
| Admin menyalahgunakan dev tool di server hidup | `logDevActions = true` default, permission `dev.*` terpisah dari `player.*` |
| Payload NUI besar bikin CEF lag | Paginasi server-side + virtualized list + budget 64 KB per pesan |
| Fork LGPL dianggap bisa dijual tertutup | Didokumentasikan di PRD & README, turunan wajib LGPL-3.0 |
| Orang menambah `config/server.lua` ke `files{}` untuk "memperbaiki" error require di client, boundary-nya hilang dalam satu baris | Guard nomor 2 di 6.4 gagal kalau file itu muncul di manifest, jalan sebelum commit dan di CI, plus acceptance criteria 10 |
| Key config baru salah taruh di `config/shared.lua`, webhook atau threshold watchdog bocor ke client | Review tiap tambahan key shared, dan `config/shared.lua` dijaga tetap sekecil mungkin, saat ini satu key |
| Typo key config tidak error, cuma `nil`, karena modul mengembalikan tabel biasa | Validator wajib di P0 memeriksa key yang wajib ada dan menolak key tak dikenal saat start, lihat 11 |

---

## 16. Pertanyaan terbuka

1. **Nama rank & ACE group** — apakah `group.mod` / `group.admin` / `group.owner` cocok dengan setup txAdmin / server.cfg kamu sekarang?
2. **Satu DB untuk beberapa server?** Kalau ya, perlu kolom `server_id` di bans & logs sejak P0.
3. **Mute voice** — pakai `pma-voice` atau sistem lain?
4. **Appeal** — cukup link Discord, atau perlu format ID ban khusus untuk tiket?
5. **Screenshot** — `screenshot-basic` boleh dipasang? Kalau tidak, F1.9 dihapus dari v1.
6. **Riwayat pemain offline** — perlu tabel `hype_admin_players` (cache license, nama terakhir, playtime, first/last seen) supaya pencarian offline enak? Belum masuk schema di atas.
7. **Bahasa default.** Default sudah saya terapkan, `Config.language = 'id'` di section 11, dengan fallback per key ke `en` yang sudah ada di `shared/init.lua`. Kalau kamu mau `en` tetap utama, ganti satu baris itu dan `id.json` jadi opsional.
