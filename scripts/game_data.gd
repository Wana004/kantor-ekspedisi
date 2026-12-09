class_name GameData
extends RefCounted
## Data statis game: kantor, sifat, posisi, nama.
## Semua angka keseimbangan ada di sini supaya gampang diubah.

const START_MONEY := 8000000
const START_RATING := 3.0
const AD_COST := 100000
const COMPENSATION_PER_DAMAGE := 25000
const BANKRUPT_LIMIT := -3000000

const POSITIONS := ["sortir", "kurir", "gudang", "cs"]
const POSITION_LABEL := {
	"sortir": "Admin / Sortir",
	"kurir": "Kurir",
	"gudang": "Gudang",
	"cs": "Customer Service",
}

# Kapasitas paket per hari per poin kecepatan.
const SORT_PER_SPEED := 8.0
const COURIER_PER_SPEED := 6.0
const WAREHOUSE_PER_SPEED := 5.0

const OFFICES := {
	"ruko": {
		"name": "Ruko Kecil di Kota",
		"desc": "Dekat pelanggan, paket lumayan banyak, tapi tempat sempit.",
		"rent": 250000, "slots": 4, "demand": 60, "fee": 18000,
	},
	"gudang": {
		"name": "Gudang di Pinggiran",
		"desc": "Luas dan murah, tapi jauh dari pelanggan sehingga paket lebih sedikit.",
		"rent": 140000, "slots": 8, "demand": 45, "fee": 16000,
	},
	"kios": {
		"name": "Kios di Pasar / Mall",
		"desc": "Paket membanjir, tapi sewa mahal dan tim awal kewalahan. Level sulit.",
		"rent": 450000, "slots": 5, "demand": 100, "fee": 18000,
	},
	"desa": {
		"name": "Pos di Desa",
		"desc": "Sepi dan tanpa saingan, ongkir besar. Murah dan aman untuk belajar.",
		"rent": 50000, "slots": 3, "demand": 22, "fee": 20000,
	},
}

# speed_mult: pengali kecepatan, care_add: tambahan ketelitian,
# friendly_add: tambahan keramahan, drain: pengali capek, absent: peluang izin per hari.
const TRAITS := {
	"Rajin": {"desc": "Jarang izin dan tidak cepat capek.", "speed_mult": 1.0, "care_add": 0, "friendly_add": 0, "drain": 0.8, "absent": 0.0},
	"Ceroboh": {"desc": "Cepat tapi sering salah.", "speed_mult": 1.25, "care_add": -3, "friendly_add": 0, "drain": 1.0, "absent": 0.05},
	"Perfeksionis": {"desc": "Lambat tapi nyaris tanpa salah.", "speed_mult": 0.8, "care_add": 3, "friendly_add": 0, "drain": 1.0, "absent": 0.05},
	"Suka ngobrol": {"desc": "Ramah tapi mengurangi kecepatan.", "speed_mult": 0.85, "care_add": 0, "friendly_add": 2, "drain": 1.0, "absent": 0.05},
	"Kuat angkat": {"desc": "Hebat di gudang (kapasitas gudang x1,5).", "speed_mult": 1.0, "care_add": 0, "friendly_add": 0, "drain": 1.0, "absent": 0.05},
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

## Gaji pasar untuk statistik tertentu (patokan gaji yang dianggap wajar).
static func market_wage(speed: int, care: int, friendly: int) -> int:
	return 30000 + (speed + care + friendly) * 3000
