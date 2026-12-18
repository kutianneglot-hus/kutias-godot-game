extends RefCounted
class_name GameConfig

## Global Level & Difficulty Configuration
## Persists selected level and difficulty across scene reloads.

enum Difficulty { EASY = 0, HARD = 1, INSANE = 2, IMPOSSIBLE = 3 }
enum LevelId { MANHATTAN_TWILIGHT = 0, MIDNIGHT_BLACKOUT = 1, INDUSTRIAL_DOCKS = 2, SKYLINE_DAWN = 3 }

static var selected_level: int = LevelId.MANHATTAN_TWILIGHT
static var selected_difficulty: int = Difficulty.HARD
static var show_menu_on_load: bool = true

static func get_difficulty_data(diff_id: int = selected_difficulty) -> Dictionary:
	match diff_id:
		Difficulty.EASY:
			return {
				"id": Difficulty.EASY,
				"name": "ЛЕГКО",
				"color": Color(0.28, 0.92, 0.45),
				"desc": "Повышенное здоровье, меньше урона от зомби, щедрый вампиризм за убийства.",
				"player_max_hp": 140.0,
				"zombie_hp_mult": 0.70,
				"zombie_speed_mult": 0.82,
				"zombie_dmg_mult": 0.60,
				"zombie_climb_mult": 0.75,
				"max_zombies": 10,
				"rooftop_max_zombies": 6,
				"spawn_interval": 3.0,
				"rooftop_spawn_interval": 2.8,
				"kill_heal_base": 12.0,
				"kill_heal_headshot": 18.0,
				"ammo_mult": 1.5,
				"runner_chance": 0.18,
				"brute_chance": 0.07,
				"stand_duration": 45.0,
			}
		Difficulty.HARD:
			return {
				"id": Difficulty.HARD,
				"name": "СЛОЖНО",
				"color": Color(0.95, 0.75, 0.18),
				"desc": "Сбалансированное выживание: быстрые орды, умные скалолазы, умеренный хил.",
				"player_max_hp": 100.0,
				"zombie_hp_mult": 1.0,
				"zombie_speed_mult": 1.0,
				"zombie_dmg_mult": 1.0,
				"zombie_climb_mult": 1.0,
				"max_zombies": 15,
				"rooftop_max_zombies": 9,
				"spawn_interval": 2.0,
				"rooftop_spawn_interval": 2.0,
				"kill_heal_base": 8.0,
				"kill_heal_headshot": 12.0,
				"ammo_mult": 1.0,
				"runner_chance": 0.28,
				"brute_chance": 0.12,
				"stand_duration": 60.0,
			}
		Difficulty.INSANE:
			return {
				"id": Difficulty.INSANE,
				"name": "БЕЗУМНО",
				"color": Color(1.0, 0.42, 0.15),
				"desc": "Агрессивные бегуны и громилы, молниеносный штурм стен, высокий урон.",
				"player_max_hp": 100.0,
				"zombie_hp_mult": 1.45,
				"zombie_speed_mult": 1.20,
				"zombie_dmg_mult": 1.55,
				"zombie_climb_mult": 1.38,
				"max_zombies": 22,
				"rooftop_max_zombies": 13,
				"spawn_interval": 1.3,
				"rooftop_spawn_interval": 1.4,
				"kill_heal_base": 6.0,
				"kill_heal_headshot": 10.0,
				"ammo_mult": 0.85,
				"runner_chance": 0.42,
				"brute_chance": 0.18,
				"stand_duration": 70.0,
			}
		_:
			# IMPOSSIBLE
			return {
				"id": Difficulty.IMPOSSIBLE,
				"name": "НЕВОЗМОЖНО",
				"color": Color(0.98, 0.14, 0.20),
				"desc": "Кошмар Манхэттена: двойное ХП врагов, смертельный урон, 30 зомби одновременно.",
				"player_max_hp": 85.0,
				"zombie_hp_mult": 2.0,
				"zombie_speed_mult": 1.38,
				"zombie_dmg_mult": 2.25,
				"zombie_climb_mult": 1.72,
				"max_zombies": 30,
				"rooftop_max_zombies": 18,
				"spawn_interval": 0.85,
				"rooftop_spawn_interval": 0.95,
				"kill_heal_base": 5.0,
				"kill_heal_headshot": 8.0,
				"ammo_mult": 0.75,
				"runner_chance": 0.50,
				"brute_chance": 0.25,
				"stand_duration": 80.0,
			}


static func get_level_data(lvl_id: int = selected_level) -> Dictionary:
	match lvl_id:
		LevelId.MIDNIGHT_BLACKOUT:
			return {
				"id": LevelId.MIDNIGHT_BLACKOUT,
				"name": "Ночной Блэк-аут",
				"subtitle": "Полночь в центре Нью-Йорка • Густой туман • 4 маяка",
				"time_of_day": 23.35,
				"theme": "night_downtown",
				"fog_enabled": true,
				"fog_density": 0.0085,
				"fog_color": Color(0.05, 0.07, 0.11),
				"wetness": 0.72,
				"beacons_count": 4,
				"rooftop_height": 78.0,
				"tower_name": "Башня Таймс-Сквер",
				"city_seed": 20269911,
				"spawn_pos": Vector3(-13.0, 0.35, -42.0),
			}
		LevelId.INDUSTRIAL_DOCKS:
			return {
				"id": LevelId.INDUSTRIAL_DOCKS,
				"name": "Промзона и Заводы",
				"subtitle": "Закат над промрайоном • Склады, трубы и баррикады • 3 маяка",
				"time_of_day": 18.25,
				"theme": "industrial",
				"fog_enabled": true,
				"fog_density": 0.0045,
				"fog_color": Color(0.32, 0.20, 0.14),
				"wetness": 0.28,
				"beacons_count": 3,
				"rooftop_height": 62.0,
				"tower_name": "Промышленная Цитадель",
				"city_seed": 77441122,
				"spawn_pos": Vector3(-13.0, 0.35, 30.0),
			}
		LevelId.SKYLINE_DAWN:
			return {
				"id": LevelId.SKYLINE_DAWN,
				"name": "Осада Небоскрёбов",
				"subtitle": "Золотой рассвет • Коммерческий и жилой кварталы • 3 маяка",
				"time_of_day": 6.45,
				"theme": "dawn_skyline",
				"fog_enabled": true,
				"fog_density": 0.0038,
				"fog_color": Color(0.45, 0.34, 0.28),
				"wetness": 0.42,
				"beacons_count": 3,
				"rooftop_height": 92.0,
				"tower_name": "Метрополитен-Тауэр",
				"city_seed": 55228833,
				"spawn_pos": Vector3(36.0, 0.35, -18.0),
			}
		_:
			# MANHATTAN_TWILIGHT
			return {
				"id": LevelId.MANHATTAN_TWILIGHT,
				"name": "Манхэттен — Сумерки",
				"subtitle": "Классический Таймс-Сквер и Эмпайр-стейт • 3 маяка",
				"time_of_day": 19.05,
				"theme": "manhattan",
				"fog_enabled": false,
				"fog_density": 0.0018,
				"fog_color": Color(0.18, 0.20, 0.28),
				"wetness": 0.45,
				"beacons_count": 3,
				"rooftop_height": 84.0,
				"tower_name": "Эмпайр-стейт",
				"city_seed": 20261112,
				"spawn_pos": Vector3(-13.0, 0.35, -42.0),
			}


static func get_all_levels() -> Array[Dictionary]:
	return [
		get_level_data(LevelId.MANHATTAN_TWILIGHT),
		get_level_data(LevelId.MIDNIGHT_BLACKOUT),
		get_level_data(LevelId.INDUSTRIAL_DOCKS),
		get_level_data(LevelId.SKYLINE_DAWN),
	]


static func get_all_difficulties() -> Array[Dictionary]:
	return [
		get_difficulty_data(Difficulty.EASY),
		get_difficulty_data(Difficulty.HARD),
		get_difficulty_data(Difficulty.INSANE),
		get_difficulty_data(Difficulty.IMPOSSIBLE),
	]
