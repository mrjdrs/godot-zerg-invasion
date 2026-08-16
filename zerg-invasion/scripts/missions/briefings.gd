class_name MissionBriefings
extends RefCounted

const DATA := {
	"silo_food": {
		"mission": "silo",
		"title": "沦陷粮仓",
		"crate": "应急粮",
		"objective": "运出至少 3 箱应急粮，到南侧撤离灯按 E。",
		"hub_lines": [
			"班长：食堂报了，库存只够撑到后天。",
			"上级要后勤把沦陷仓里还能吃的运回来。",
			"不是去逞能。九区今晚还要开饭。先去军需请领，再出动。",
		],
		"field_lines": [
			"班长的令还在耳边：口粮只够两天。",
			"只拿得动的带走。超重会跑不动。",
			"南边撤离灯亮着才算活着回来。",
		],
	},
	"silo_patrol": {
		"mission": "silo",
		"title": "沦陷粮仓",
		"crate": "口粮",
		"objective": "给外围巡逻队运回至少 3 箱口粮，南侧撤离。",
		"hub_lines": [
			"班长：外围巡逻队口粮告急，有人已经在啃压缩饼干渣。",
			"队长批了粮仓线。把能吃的运回来，他们才能继续守灯。",
			"先去军需请领定额，再走。",
		],
		"field_lines": [
			"这趟是给巡逻队的口粮，不是给你自己囤。",
			"装上就走。南侧撤离灯是活路。",
		],
	},
	"silo_oil": {
		"mission": "silo",
		"title": "沦陷粮仓",
		"crate": "油桶",
		"objective": "带回至少 3 桶植物油，供发电机，南侧撤离。",
		"hub_lines": [
			"班长：发电机还在喝油。工兵说粮仓里还有桶装植物油。",
			"灯灭了，九区今晚就瞎。这趟是保供电，不是逛仓库。",
			"去军需领弹和医药，领完集合。",
		],
		"field_lines": [
			"油桶比粮袋沉。超重就丢，灯比多一桶重要。",
			"南边撤离灯亮着才算完成命令。",
		],
	},
	"ruins_med": {
		"mission": "ruins",
		"title": "居民区废墟",
		"crate": "药品",
		"objective": "带回 3 份药品，供卫生所，东侧撤离。",
		"hub_lines": [
			"班长：昨夜巡逻有人挂彩，卫生所纱布见底。",
			"队长批了废墟线：去居民区翻药品和夹板。",
			"活着回来比多拿一箱重要。先去军需请领。",
		],
		"field_lines": [
			"卫生所在等这批药。废墟比粮仓更黑。",
			"别清图。探路、装上、跑。东侧撤离。",
		],
	},
	"ruins_radio": {
		"mission": "ruins",
		"title": "居民区废墟",
		"crate": "零件",
		"objective": "带回 3 份电台零件，东侧撤离。",
		"hub_lines": [
			"班长：通讯班的电台又炸了。没有零件，外围呼叫听不见。",
			"上级要你去废墟里翻还能用的元件。",
			"领完弹药再走。别在废墟里开枪吓人。",
		],
		"field_lines": [
			"这趟要的是零件，不是纪念品。",
			"用手电探路。东侧撤离灯亮着就撤。",
		],
	},
	"ruins_wall": {
		"mission": "ruins",
		"title": "居民区废墟",
		"crate": "结构件",
		"objective": "带回 3 份结构件，给工兵补围墙，东侧撤离。",
		"hub_lines": [
			"班长：工兵要废墟里的结构件补围墙。墙缺一块，虫就从那儿钻。",
			"这不是搜刮私货。带回能钉上的东西。",
			"军需按定额发，发完就出动。",
		],
		"field_lines": [
			"围墙缺的是结构件。拿得动就走。",
			"东侧撤离。别跟虫耗。",
		],
	},
	"trial_hold": {
		"mission": "trial",
		"title": "夜间紧急断后",
		"crate": "最后一箱",
		"objective": "把最后一箱送到南侧撤离灯，然后断后。",
		"hub_lines": [
			"队长：你这几次执行得很干净。今晚紧急任务。",
			"虫潮截了撤离道。这不是日常搜寻。你留下断后。",
			"去军需领步枪。灯不能灭。活着回来，编制批火力组。",
		],
		"field_lines": [
			"队长：这票变了。虫潮截道。",
			"你留下断后。步枪已经按令配发。灯不能灭。",
			"把箱子送到撤离点，再挡住两波。",
		],
	},
}


static func by_id(id: String) -> Dictionary:
	if DATA.has(id):
		return DATA[id]
	return DATA["silo_food"]


static func ids_for(mission: String) -> PackedStringArray:
	match mission:
		"silo":
			return PackedStringArray(["silo_food", "silo_patrol", "silo_oil"])
		"ruins":
			return PackedStringArray(["ruins_med", "ruins_radio", "ruins_wall"])
		"trial":
			return PackedStringArray(["trial_hold"])
		_:
			return PackedStringArray(["silo_food"])
