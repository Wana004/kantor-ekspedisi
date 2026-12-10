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

const POSITIONS := ["sortir", "kurir", "gudang", "cs"]
const POSITION_LABEL := {
	"sortir": "Admin / Sortir",
	"kurir": "Kurir",
	"gudang": "Gudang",
	"cs": "Customer Service",
}
const POSITION_COLOR := {
	"sortir": Color("4aa8ff"),
	"kurir": Color("ffb627"),
	"gudang": Color("3ddc97"),
	"cs": Color("b388ff"),
}

# Kapasitas paket per hari per poin kecepatan (sortir dan gudang).
const SORT_PER_SPEED := 8.0
const WAREHOUSE_PER_SPEED := 5.0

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

const OFFICES := {
	"ruko": {
		"name": "Ruko Kecil di Kota",
		"desc": "Dekat pelanggan, paket lumayan banyak, tapi tempat sempit.",
		"rent": 250000, "slots": 4, "demand": 60, "fee": 18000, "park": 3,
	},
	"gudang": {
		"name": "Gudang di Pinggiran",
		"desc": "Luas dan murah, tapi jauh dari pelanggan sehingga paket lebih sedikit.",
		"rent": 140000, "slots": 8, "demand": 45, "fee": 16000, "park": 6,
	},
	"kios": {
		"name": "Kios di Pasar / Mall",
		"desc": "Paket membanjir, tapi sewa mahal dan tim awal kewalahan. Level sulit.",
		"rent": 450000, "slots": 5, "demand": 100, "fee": 18000, "park": 3,
	},
	"desa": {
		"name": "Pos di Desa",
		"desc": "Sepi dan tanpa saingan, ongkir besar. Murah dan aman untuk belajar.",
		"rent": 50000, "slots": 3, "demand": 22, "fee": 20000, "park": 3,
	},
}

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
