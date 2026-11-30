## Milestones: long-term goals with small permanent rewards. They also work
## as achievements (see Game.unlock_achievement).
##
## counter: which Game.counters entry is checked. reward: a stat bonus in the
## same format as upgrades ("multiply" adds that share, "add" adds the amount).
class_name Milestones

const ALL: Array = [
	{"id": "first_barf", "name": "First blarf", "text": "Blarf into a trough.", "counter": "barfs", "goal": 1, "stat": "cud_per_grass", "mode": "multiply", "amount": 0.05, "reward": "+5% Cud"},
	{"id": "barf_100", "name": "Regular", "text": "Blarf 100 times.", "counter": "barfs", "goal": 100, "stat": "cud_per_grass", "mode": "multiply", "amount": 0.1, "reward": "+10% Cud"},
	{"id": "barf_1000", "name": "Professional", "text": "Blarf 1,000 times.", "counter": "barfs", "goal": 1000, "stat": "cud_per_grass", "mode": "multiply", "amount": 0.15, "reward": "+15% Cud"},
	{"id": "barf_10000", "name": "Legend of the trough", "text": "Blarf 10,000 times.", "counter": "barfs", "goal": 10000, "stat": "cud_per_grass", "mode": "multiply", "amount": 0.2, "reward": "+20% Cud"},
	{"id": "grass_2k", "name": "Lawn care", "text": "Eat 2,000 grass.", "counter": "grass", "goal": 2000, "stat": "eat_rate", "mode": "multiply", "amount": 0.05, "reward": "+5% eating speed"},
	{"id": "grass_50k", "name": "Landscaper", "text": "Eat 50,000 grass.", "counter": "grass", "goal": 50000, "stat": "eat_rate", "mode": "multiply", "amount": 0.1, "reward": "+10% eating speed"},
	{"id": "steps", "name": "Long walks", "text": "Walk 10,000 steps.", "counter": "steps", "goal": 10000, "stat": "goat_speed", "mode": "multiply", "amount": 0.05, "reward": "+5% speed"},
	{"id": "pets_10", "name": "Good goat", "text": "Pet goats 10 times. They appreciate it, silently.", "counter": "pets", "goal": 10, "stat": "belly_size", "mode": "multiply", "amount": 0.05, "reward": "+5% belly"},
	{"id": "pets_100", "name": "Very good goat", "text": "Pet goats 100 times.", "counter": "pets", "goal": 100, "stat": "streak_max", "mode": "add", "amount": 0.05, "reward": "+0.05 streak bonus"},
	{"id": "helpers_10", "name": "Small herd", "text": "Have 10 helpers.", "counter": "helpers", "goal": 10, "stat": "goat_speed", "mode": "multiply", "amount": 0.05, "reward": "+5% speed"},
	{"id": "helpers_50", "name": "Big herd", "text": "Have 50 helpers.", "counter": "helpers", "goal": 50, "stat": "cud_per_grass", "mode": "multiply", "amount": 0.1, "reward": "+10% Cud"},
	{"id": "streak_20", "name": "In the zone", "text": "Keep a munch streak going for 20 seconds.", "counter": "best_streak", "goal": 20, "stat": "streak_max", "mode": "add", "amount": 0.1, "reward": "+0.1 streak bonus"},
	{"id": "weeds_500", "name": "Weed whacker", "text": "Eat 500 weeds.", "counter": "weeds", "goal": 500, "stat": "weed_value", "mode": "add", "amount": 0.5, "reward": "Weeds worth more"},
	{"id": "apples_50", "name": "An apple a day", "text": "Eat 50 apples.", "counter": "apples", "goal": 50, "stat": "apple_value", "mode": "multiply", "amount": 0.25, "reward": "+25% apple value"},
	{"id": "rocks_10", "name": "Hard headed", "text": "Smash 10 rocks.", "counter": "rocks", "goal": 10, "stat": "cud_per_grass", "mode": "multiply", "amount": 0.05, "reward": "+5% Cud"},
	{"id": "tips_20", "name": "Trough tipper", "text": "Tip out 20 full troughs.", "counter": "tips", "goal": 20, "stat": "trough_drain", "mode": "multiply", "amount": 0.2, "reward": "Troughs drain 20% faster"},
	{"id": "cud_1m", "name": "Cud millionaire", "text": "Earn 1,000,000 Cud.", "counter": "cud_lifetime", "goal": 1000000, "stat": "cud_per_grass", "mode": "multiply", "amount": 0.2, "reward": "+20% Cud"},
	{"id": "fields_3", "name": "Well travelled", "text": "Clear 3 fields.", "counter": "fields_cleared", "goal": 3, "stat": "belly_size", "mode": "multiply", "amount": 0.1, "reward": "+10% belly"},
	{"id": "stars_9", "name": "Overachiever", "text": "Collect 9 field stars.", "counter": "stars", "goal": 9, "stat": "cud_per_grass", "mode": "multiply", "amount": 0.1, "reward": "+10% Cud"},
	{"id": "hats_3", "name": "Fashion", "text": "Own 3 hats.", "counter": "hats", "goal": 3, "stat": "goat_speed", "mode": "multiply", "amount": 0.03, "reward": "+3% speed"},
]
