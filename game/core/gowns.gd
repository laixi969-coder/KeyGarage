extends RefCounted

const FIELDS=["dress","hair","crown","cheek","lips","sticker"]

# Persistent dress numbers are append-only. The original three slots stay put.
# sheet and side identify a full outfit. face is the eye centre within its
# 768 x 1024 cell, used for makeup and independently chosen hair.
const SETS=[
	{"name":"玫瑰公主","sheet":"sisters","side":0,"hair":0,"crown":1,"face":Vector2(391,126)},
	{"name":"紫藤花语","sheet":"violet","side":0,"hair":1,"crown":2,"face":Vector2(390,128)},
	{"name":"冰雪公主","sheet":"sisters","side":1,"hair":2,"crown":0,"face":Vector2(374,126)},
	{"name":"珍珠海湾","legacy":2,"sheet":"gown_tide","side":0,"hair":0,"crown":0,"face":Vector2(374,126)},
	{"name":"天鹅湖","legacy":2,"sheet":"gown_tide","side":1,"hair":2,"crown":0,"face":Vector2(380,126)},
	{"name":"杏花春风","legacy":0,"sheet":"gown_garden","side":0,"hair":0,"crown":2,"face":Vector2(369,126)},
	{"name":"铃兰森林","legacy":2,"sheet":"gown_garden","side":1,"hair":2,"crown":2,"face":Vector2(372,126)},
	{"name":"星月斗篷","legacy":1,"sheet":"gown_sky","side":0,"hair":0,"crown":1,"face":Vector2(393,126)},
	{"name":"晨曦金纱","legacy":0,"sheet":"gown_sky","side":1,"hair":2,"crown":1,"face":Vector2(351,126)},
	{"name":"蝴蝶花园","legacy":1,"sheet":"gown_waltz","side":0,"hair":0,"crown":2,"face":Vector2(391,126)},
	{"name":"樱桃乐章","legacy":0,"sheet":"gown_waltz","side":1,"hair":2,"crown":1,"face":Vector2(375,126)},
]

# Both the thumbnail and the stage use the transparent gutter. On the sky
# sheet this falls 26 px left of centre, inside the gold skirt otherwise.
static func region(outfit):
	var split=742 if outfit.sheet=="gown_sky" else 768
	return Rect2(0,0,split,1024) if outfit.side==0 else Rect2(split,0,1536-split,1024)

# Closest original colour, for a three-slot reader.
static func legacy_slot(slot):
	return SETS[int(slot)].legacy
