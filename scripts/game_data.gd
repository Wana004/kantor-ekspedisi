class_name GameData
extends RefCounted
## Data statis game: kantor, sifat, posisi, kendaraan, nama.
## Semua angka keseimbangan ada di sini supaya gampang diubah.

const SAVE_VERSION := 2

const START_MONEY := 8000000
const START_RATING := 3.0
const AD_COST := 100000
const COMPENSATION_PER_DAMAGE := 25000
const BANKRUPT_LIMIT := -3000000
const SELL_RATIO := 0.6

const POSITIONS := ["kasir", "sortir", "kurir", "cs"]
const POSITION_LABEL := {
	"kasir": "Kasir Warung",
	"sortir": "Admin Paket",
	"kurir": "Kurir",
	"cs": "Pelayanan",
	"gudang": "Kasir Warung",
}
const POSITION_COLOR := {
	"kasir": Color("3ddc97"),
	"sortir": Color("4aa8ff"),
	"kurir": Color("ffb627"),
	"cs": Color("b388ff"),
	"gudang": Color("3ddc97"),
}

# Kapasitas per hari per poin kecepatan.
const SORT_PER_SPEED := 8.0
const SERVE_PER_SPEED := 6.0      # pembeli yang bisa dilayani kasir
const ITEMS_PER_CUSTOMER := 3.0   # barang yang dibeli tiap pembeli

# Pemilik warung (Bu Rahma) ikut melayani tanpa digaji.
const OWNER_SERVE := 22
const OWNER_SERVE_PER_LEVEL := 3
const OWNER_SORT := 10
const OWNER_SORT_PER_LEVEL := 2

# Stok barang warung
const SHELF_BASE := 100
const SHELF_PER_LEVEL := 40
const START_STOCK := 90
const STOCK_ORDER := ["sembako", "minuman", "harian"]
const STOCK := {
	"sembako": {"name": "Sembako", "hint": "Beras, minyak, gula, mi instan", "cost": 10200, "price": 12500, "share": 0.40},
	"minuman": {"name": "Minuman dan Jajanan", "hint": "Teh, kopi saset, air mineral, kerupuk", "cost": 4000, "price": 6500, "share": 0.35},
	"harian": {"name": "Kebutuhan Harian", "hint": "Sabun, deterjen, pasta gigi, baterai", "cost": 7000, "price": 9500, "share": 0.25},
}
const COOLER_PRICE_BONUS := 500   # kulkas membuat minuman bisa dijual lebih mahal

# Kurir: perjalanan per hari = TRIP_BASE + kecepatan * TRIP_PER_SPEED,
# tiap perjalanan membawa muatan sesuai kendaraan. Tanpa kendaraan kurir jalan kaki.
const TRIP_BASE := 2.0
const TRIP_PER_SPEED := 0.4
const WALK_LOAD := 3

const VEHICLE_ORDER := ["moto", "boks", "truk"]
const VEHICLES := {
	"moto": {
		"name": "Motor Pengantar",
		"desc": "Lincah di gang sempit dan irit BBM, tapi muatannya sedikit.",
		"price": 3500000, "load": 8, "fuel": 30000,
	},
	"boks": {
		"name": "Mobil Boks",
		"desc": "Muat banyak paket sekali jalan. BBM lumayan.",
		"price": 14000000, "load": 20, "fuel": 110000,
	},
	"truk": {
		"name": "Truk Engkel",
		"desc": "Angkut paling banyak. Mahal dibeli dan boros BBM.",
		"price": 32000000, "load": 40, "fuel": 240000,
	},
}

# Lokasi warung. Kunci lama (ruko, gudang, kios, desa) dipertahankan agar gambar latar tetap cocok.
# rent = biaya tetap harian (listrik, iuran, sewa). walkin = pembeli per hari.
# demand = paket titipan per hari kalau sudah jadi agen resmi penuh.
const OFFICES := {
	"desa": {
		"name": "Kampung Sukamaju",
		"desc": "Warung peninggalan suami di kampung. Sepi tapi tenang, biaya murah. Cocok untuk belajar.",
		"rent": 40000, "slots": 3, "walkin": 40, "demand": 22, "fee": 20000, "park": 3,
	},
	"gudang": {
		"name": "Pinggir Jalan Raya",
		"desc": "Halaman luas dan parkir lega. Pembeli banyak yang cuma lewat, jadi stok harus pas.",
		"rent": 100000, "slots": 8, "walkin": 55, "demand": 45, "fee": 16000, "park": 6,
	},
	"ruko": {
		"name": "Perumahan Padat",
		"desc": "Pelanggan tetap banyak dan paket lumayan, tapi tempat sempit.",
		"rent": 180000, "slots": 4, "walkin": 70, "demand": 60, "fee": 18000, "park": 3,
	},
	"kios": {
		"name": "Dekat Pasar",
		"desc": "Pembeli membanjir, biaya mahal, dan tim awal pasti kewalahan. Level sulit.",
		"rent": 300000, "slots": 5, "walkin": 110, "demand": 100, "fee": 18000, "park": 3,
	},
}
const OFFICE_ORDER := ["desa", "gudang", "ruko", "kios"]

# Upgrade berlevel. Level 1 = warung awal. Tiap pembelian menaikkan level 1.
# cust = pengali pembeli, slots/park = tambahan, dll.
const UPGRADES := [
	{"level": 2, "name": "Etalase Kaca", "cost": 1000000, "cust": 1.10, "slots": 0, "park": 0,
		"desc": "Barang tertata rapi dan higienis. Pembeli bertambah 10%."},
	{"level": 3, "name": "Kulkas Minuman Dingin", "cost": 2000000, "cust": 1.10, "slots": 0, "park": 0,
		"desc": "Es teh dan minuman dingin laku keras. Pembeli +10% dan harga minuman naik."},
	{"level": 4, "name": "Tenda dan Kursi Pelanggan", "cost": 3000000, "cust": 1.10, "slots": 1, "park": 0,
		"desc": "Pembeli betah ngopi di warung. Pembeli +10% dan 1 tempat karyawan baru."},
	{"level": 5, "name": "Pembayaran QRIS", "cost": 4500000, "cust": 1.15, "slots": 0, "park": 0,
		"desc": "Bayar tanpa uang tunai. Pembeli +15% dan rating naik sedikit."},
	{"level": 6, "name": "Rak Paket dan Timbangan", "cost": 5500000, "cust": 1.0, "slots": 0, "park": 1,
		"desc": "Jadi mitra resmi agen paket. Paket masuk jauh lebih banyak dan parkir +1."},
	{"level": 7, "name": "CCTV", "cost": 7000000, "cust": 1.0, "slots": 0, "park": 0,
		"desc": "Paket rusak dan salah sortir berkurang, ganti rugi separuh."},
	{"level": 8, "name": "WiFi Gratis", "cost": 9000000, "cust": 1.12, "slots": 0, "park": 0,
		"desc": "Anak muda nongkrong di warung. Pembeli +12% dan karyawan lebih betah."},
	{"level": 9, "name": "Ruang Sortir Belakang", "cost": 12000000, "cust": 1.0, "slots": 2, "park": 1,
		"desc": "Ruang khusus paket. Tempat karyawan +2 dan parkir +1."},
	{"level": 10, "name": "Papan Nama Besar", "cost": 16000000, "cust": 1.15, "slots": 0, "park": 2,
		"desc": "Warungmu jadi buah bibir. Pembeli +15% dan parkir +2."},
]
const MAX_LEVEL := 10
# Pengali paket masuk menurut level (sebelum jadi mitra resmi paketnya sedikit).
const PKG_MULT := [0.20, 0.25, 0.30, 0.40, 0.55, 1.0, 1.0, 1.1, 1.2, 1.3]

# Cerita per level. Tiap baris: [pembicara, kalimat].
const STORY := {
	1: {"title": "Bab 1: Warung Peninggalan", "lines": [
		["Narator", "Sejak Pak Haji berpulang, warung kecil di depan rumah ini jadi satu-satunya sumber uang keluarga."],
		["Bu Rahma", "Pelan-pelan saja. Yang penting stok ada dan pembeli pulang dengan senyum."],
		["Dimas", "Bu, kalau ada rezeki kita rapikan warungnya ya. Aku cari ide dari kota."],
	]},
	2: {"title": "Bab 2: Etalase Baru", "lines": [
		["Bu Rahma", "Barang jualan sekarang di balik kaca, bersih dan rapi."],
		["Mak Isah", "Wah, Bu Rahma, kayak toko di kota saja. Saya belanja sering-sering ya."],
		["Dimas", "Pelan-pelan, Bu. Nanti kita tambah kulkas biar es teh bisa dijual."],
	]},
	3: {"title": "Bab 3: Es Teh Dingin", "lines": [
		["Pak RT", "Siang-siang begini minum es teh dingin, nikmatnya bukan main!"],
		["Bu Rahma", "Kulkasnya baru dingin tadi pagi, Pak. Sudah habis sepuluh gelas."],
		["Mang Ujang", "Bu, saya kurir. Boleh titip paket pelanggan di warung ini? Banyak yang tidak ada di rumah."],
	]},
	4: {"title": "Bab 4: Tempat Ngopi", "lines": [
		["Dimas", "Tenda dan kursinya sudah terpasang. Orang kampung bisa ngobrol sambil ngopi."],
		["Bu Rahma", "Ramai begini Ibu butuh bantuan. Sepertinya sudah waktunya cari karyawan."],
		["Pak RT", "Warung Ibu jadi tempat kumpul warga. Ini kebanggaan kampung kita."],
	]},
	5: {"title": "Bab 5: Bayar Pakai QRIS", "lines": [
		["Dimas", "Bu, ini stiker QRIS-nya. Anak muda sekarang jarang bawa uang tunai."],
		["Bu Rahma", "Ibu masih bingung, tapi katanya uangnya langsung masuk ke rekening."],
		["Mang Ujang", "Bu, ayo jadi agen paket resmi. Kurir lain juga sering bingung mengantar ke sini."],
	]},
	6: {"title": "Bab 6: Mitra Resmi Agen Paket", "lines": [
		["Mang Ujang", "Selamat, Bu Rahma! Mulai hari ini warung ini mitra resmi agen paket."],
		["Bu Rahma", "Timbangan dan rak paket sudah siap. Semoga paket warga aman sampai tujuan."],
		["Dimas", "Sekarang kita punya dua sumber uang: warung dan paket. Ibu hebat!"],
	]},
	7: {"title": "Bab 7: Paket yang Hilang", "lines": [
		["Pak RT", "Bu, paket tetangga sempat tertukar kemarin. Untung ketemu."],
		["Bu Rahma", "Mulai hari ini ada CCTV. Semua paket harus tercatat dengan teliti."],
		["Dimas", "Kepercayaan itu modal terbesar usaha, Bu."],
	]},
	8: {"title": "Bab 8: WiFi Gratis", "lines": [
		["Dimas", "WiFi gratis di warung! Anak-anak muda pasti betah nongkrong."],
		["Bu Rahma", "Asal mereka tetap jajan dan jangan lupa pulang waktu magrib."],
		["Mak Isah", "Cucu saya sekarang minta diantar ke warung terus. Katanya sinyalnya kencang."],
	]},
	9: {"title": "Bab 9: Ruang Sortir", "lines": [
		["Mang Ujang", "Paketnya sekarang banyak sekali. Ruang sortir di belakang ini sangat membantu."],
		["Bu Rahma", "Dulu warung ini cuma lima rak. Sekarang timnya hampir sepuluh orang."],
		["Dimas", "Bu, kuliahku hampir selesai. Aku mau pulang bantu kelola."],
	]},
	10: {"title": "Bab 10: Buah Bibir Sekecamatan", "lines": [
		["Pak Camat", "Warung Bu Rahma dijadikan contoh usaha desa. Hebat sekali!"],
		["Bu Rahma", "Terima kasih, Pak. Ini hasil kerja bersama seluruh tim dan warga."],
		["Dimas", "Bu, Bapak pasti bangga. Warung ini bukan hanya warung lagi, tapi harapan kampung."],
	]},
}

const TRAITS := {
	"Rajin": {"desc": "Jarang izin dan tidak cepat capek.", "speed_mult": 1.0, "care_add": 0, "friendly_add": 0, "drain": 0.8, "absent": 0.0},
	"Ceroboh": {"desc": "Cepat tapi sering salah.", "speed_mult": 1.25, "care_add": -3, "friendly_add": 0, "drain": 1.0, "absent": 0.05},
	"Perfeksionis": {"desc": "Lambat tapi nyaris tanpa salah.", "speed_mult": 0.8, "care_add": 3, "friendly_add": 0, "drain": 1.0, "absent": 0.05},
	"Suka ngobrol": {"desc": "Ramah tapi mengurangi kecepatan.", "speed_mult": 0.85, "care_add": 0, "friendly_add": 2, "drain": 1.0, "absent": 0.05},
	"Kuat angkat": {"desc": "Kurir membawa muatan 15% lebih banyak.", "speed_mult": 1.0, "care_add": 0, "friendly_add": 0, "drain": 1.0, "absent": 0.05},
	"Sering izin": {"desc": "Kehadiran tidak stabil (25% izin).", "speed_mult": 1.0, "care_add": 0, "friendly_add": 0, "drain": 1.0, "absent": 0.25},
	"Pemimpin": {"desc": "Menaikkan performa tim sebesar 4%.", "speed_mult": 1.0, "care_add": 0, "friendly_add": 0, "drain": 1.0, "absent": 0.05},
}

const FIRST_NAMES := [
	"Budi", "Siti", "Agus", "Dewi", "Rudi", "Rina", "Joko", "Ayu", "Dimas", "Putri",
	"Andi", "Wati", "Eko", "Fitri", "Hendra", "Lestari", "Bagas", "Mega", "Yoga", "Nur",
	"Rizky", "Sari", "Fajar", "Indah", "Tono", "Maya", "Arif", "Citra", "Bambang", "Lina",
]
const LAST_NAMES := [
	"Santoso", "Wijaya", "Pratama", "Lestari", "Saputra", "Hidayat", "Nugroho", "Kusuma",
	"Setiawan", "Rahayu", "Siregar", "Purnomo", "Utami", "Hakim", "Susanto", "Mahendra",
]


## Gaji pasar untuk statistik tertentu (patokan gaji yang wajar).
static func market_wage(speed: int, care: int, friendly: int) -> int:
	return 30000 + (speed + care + friendly) * 3000


## Muatan per perjalanan: kendaraan atau jalan kaki.
static func load_of(vehicle: Dictionary) -> int:
	if vehicle.is_empty():
		return WALK_LOAD
	return int(VEHICLES[str(vehicle["type"])]["load"])


static func fuel_of(vehicle: Dictionary) -> int:
	if vehicle.is_empty():
		return 0
	return int(VEHICLES[str(vehicle["type"])]["fuel"])


## Pasangkan kurir dengan kendaraan: kurir tercepat dapat kendaraan terbesar.
## Hasil: Array of {"emp": Dictionary, "veh": Dictionary (kosong = jalan kaki)}.
static func assign_fleet(couriers: Array, vehicles: Array) -> Array:
	var cs: Array = couriers.duplicate()
	cs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["speed"]) > int(b["speed"]))
	var vs: Array = vehicles.duplicate()
	vs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return load_of(a) > load_of(b))
	var result: Array = []
	for i in range(cs.size()):
		var v: Dictionary = {}
		if i < vs.size():
			v = vs[i]
		result.append({"emp": cs[i], "veh": v})
	return result


# ---------------------------------------------------------------- hitungan level

static func upgrade_for(level: int) -> Dictionary:
	for u in UPGRADES:
		if int(u["level"]) == level:
			return u
	return {}


static func customer_mult(level: int) -> float:
	var m: float = 1.0
	for u in UPGRADES:
		if int(u["level"]) <= level:
			m *= float(u["cust"])
	return m


static func extra_slots(level: int) -> int:
	var n: int = 0
	for u in UPGRADES:
		if int(u["level"]) <= level:
			n += int(u["slots"])
	return n


static func extra_park(level: int) -> int:
	var n: int = 0
	for u in UPGRADES:
		if int(u["level"]) <= level:
			n += int(u["park"])
	return n


static func pkg_mult(level: int) -> float:
	return float(PKG_MULT[clampi(level, 1, MAX_LEVEL) - 1])


static func shelf_cap(level: int) -> int:
	return SHELF_BASE + SHELF_PER_LEVEL * level


static func stock_price(cat: String, level: int) -> int:
	var price: int = int(STOCK[cat]["price"])
	if cat == "minuman" and level >= 3:
		price += COOLER_PRICE_BONUS
	return price
