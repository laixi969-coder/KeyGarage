extends RefCounted
# Stable card IDs, not a log of input. A location supplies a spoken word,
# its two syllables, and a short message the child can send from that place.
const CARDS={
	"light":["灯塔","dēng tǎ","I SEE A LIGHT","我看见灯光了"],
	"valley":["山谷","shān gǔ","WE GO UP","我们往上开"],
	"city":["城市","chéng shì","I SEE A BUS","我看见公交车了"],
	"bridge":["大桥","dà qiáo","WE GO OVER","我们开过去"],
	"rocks":["红山","hóng shān","I SEE RED","我看见红色了"],
	"stars":["星星","xīng xing","I SEE STARS","我看见星星了"],
	"snow":["雪山","xuě shān","IT IS COLD","天气冷了"],
	"wind":["风车","fēng chē","IT CAN SPIN","它会转圈"],
	"fuel":["加油","jiā yóu","GO GO GO","加油，冲呀"],
	"go":["出发","chū fā","WE GO","我们出发"],
	"car":["小车","xiǎo chē","I CAN DRIVE","我会开车"],
	"bike":["骑车","qí chē","I CAN RIDE","我会骑车"],
	"home":["回家","huí jiā","WE GO HOME","我们回家"],
	"road":["道路","dào lù","ON WE GO","继续出发"],
	"race":["前进","qián jìn","WE CAN WIN","我们能赢"],
	"tower":["小塔","xiǎo tǎ","UP IT GOES","小塔升起来了"],
	"palace":["城堡","chéng bǎo","WE BUILD IT","我们来搭吧"],
	"roof":["屋顶","wū dǐng","PUT IT ON","把它装上去"],
	"gown":["裙子","qún zi","I LIKE PINK","我喜欢粉色"],
	"hair":["头发","tóu fa","I LIKE IT","我喜欢它"],
	"flower":["花朵","huā duǒ","I SEE A ROSE","我看见玫瑰了"],
	"crown":["皇冠","huáng guān","IT IS GOLD","它是金色的"],
	"red":["红色","hóng sè","IT IS RED","它是红色的"],
	"pink":["粉色","fěn sè","IT IS PINK","它是粉色的"],
	"heart":["爱心","ài xīn","I LOVE YOU","我爱你"],
	"cake":["蛋糕","dàn gāo","I LIKE CAKE","我喜欢蛋糕"],
	"bread":["面包","miàn bāo","I EAT BREAD","我吃面包"],
	"pancake":["松饼","sōng bǐng","I AM HUNGRY","我饿了"],
	"meal":["吃饭","chī fàn","WE CAN EAT","我们可以吃饭啦"],
	"water":["喝水","hē shuǐ","I NEED WATER","我想喝水"],
	"table":["餐桌","cān zhuō","ALL DONE","吃完啦"],
	"night":["睡衣","shuì yī","TIME FOR BED","该睡觉了"],
	"quilt":["被子","bèi zi","I AM WARM","我很暖和"],
	"dream":["晚安","wǎn ān","GOOD NIGHT","晚安"],
	"moon":["月亮","yuè liang","I SEE THE MOON","我看见月亮了"],
	"lamp":["关灯","guān dēng","LIGHTS OFF","关灯啦"]
}
const PHRASES={
	"light":["我看见灯塔","wǒ kàn jiàn dēng tǎ"],
	"valley":["我们进山谷","wǒ men jìn shān gǔ"],
	"city":["我去城市","wǒ qù chéng shì"],
	"bridge":["我过大桥","wǒ guò dà qiáo"],
	"rocks":["红山真高","hóng shān zhēn gāo"],
	"stars":["星星亮了","xīng xing liàng le"],
	"snow":["我看见雪山","wǒ kàn jiàn xuě shān"],
	"wind":["风车转了","fēng chē zhuàn le"],
	"fuel":["我来加油","wǒ lái jiā yóu"],
	"go":["我们出发","wǒ men chū fā"],
	"car":["我开小车","wǒ kāi xiǎo chē"],
	"bike":["我会骑车","wǒ huì qí chē"],
	"home":["我们回家","wǒ men huí jiā"],
	"road":["道路真宽","dào lù zhēn kuān"],
	"race":["向前进","xiàng qián jìn"],
	"tower":["我搭小塔","wǒ dā xiǎo tǎ"],
	"palace":["我搭城堡","wǒ dā chéng bǎo"],
	"roof":["我搭屋顶","wǒ dā wū dǐng"],
	"gown":["我穿裙子","wǒ chuān qún zi"],
	"hair":["我梳头发","wǒ shū tóu fa"],
	"flower":["花朵开了","huā duǒ kāi le"],
	"crown":["我戴皇冠","wǒ dài huáng guān"],
	"red":["我爱红色","wǒ ài hóng sè"],
	"pink":["我爱粉色","wǒ ài fěn sè"],
	"heart":["我画爱心","wǒ huà ài xīn"],
	"cake":["我吃蛋糕","wǒ chī dàn gāo"],
	"bread":["我吃面包","wǒ chī miàn bāo"],
	"pancake":["我吃松饼","wǒ chī sōng bǐng"],
	"meal":["我们吃饭","wǒ men chī fàn"],
	"water":["我要喝水","wǒ yào hē shuǐ"],
	"table":["我擦餐桌","wǒ cā cān zhuō"],
	"night":["我穿睡衣","wǒ chuān shuì yī"],
	"quilt":["我盖被子","wǒ gài bèi zi"],
	"dream":["妈妈晚安","mā ma wǎn ān"],
	"moon":["月亮出来了","yuè liang chū lái le"],
	"lamp":["我要关灯","wǒ yào guān dēng"]
}
const ISLAND=["light","valley","city","bridge","rocks","stars","snow","wind"]
const POINTS=["go","fuel","race","road","home"]
const INTERVALS=[1,3,7,14,30]
const TYPES=["memory","sentence","pinyin"]
const COUNTERS=["memory","sentence","pinyin","independent","review","recalled","review_day","today"]
const DAILY_AUTO=3
const VOWELS="āáǎàēéěèīíǐìōóǒòūúǔù"
# Select among the common readings for each syllable (tones may differ).
const CHOICES={
	"我":"握窝","看":"砍刊","见":"建件","们":"门闷","去":"取区","过":"果国","真":"针阵","高":"告糕",
	"了":"乐勒","转":"专赚","来":"莱赖","开":"凯楷","会":"回灰","宽":"款髋","向":"象香","搭":"大打",
	"穿":"船串","梳":"书树","戴":"带代","画":"花话","要":"药腰","擦":"嚓","盖":"该改","妈":"马吗",
	"灯":"等登","塔":"他它","山":"闪扇","谷":"鼓骨","城":"成乘","市":"石是","大":"打答","桥":"巧敲",
	"红":"洪虹","星":"行形","雪":"学穴","风":"蜂封","车":"扯彻","加":"家夹","油":"游有","出":"初处",
	"发":"法罚","小":"笑校","骑":"七起","回":"会灰","家":"加假","道":"刀到","路":"鹿露","前":"钱千",
	"进":"金近","堡":"宝包","屋":"五午","顶":"丁定","裙":"群","子":"字紫","头":"投透","花":"画话",
	"朵":"多躲","皇":"黄晃","冠":"关管","色":"涩塞","粉":"分份","爱":"矮艾","心":"新信","蛋":"单但",
	"糕":"高告","面":"棉免","包":"宝抱","松":"送颂","饼":"冰病","吃":"池尺","饭":"帆反","喝":"河合",
	"水":"睡谁","餐":"参蚕","桌":"捉着","睡":"水谁","衣":"一椅","被":"杯北","晚":"玩弯","安":"按岸",
	"月":"越约","亮":"两凉","关":"管观"
}

static func location(g):
	if g.p.theme=="castle":
		var d=g.palace.data
		match d.room:
			"build":
				if d.built in [3,4]:return "roof"
				return "tower" if d.built in [0,1,6,7] else "palace"
			"dress":return ["gown","hair","crown"][g.palace.task]
			"make":return ["pink","red","flower"][g.palace.task]
			"eat":
				if d.meal==0:return ["pancake","cake","bread"][int(d.food)]
				return ["","meal","meal","table"][int(d.meal)]
			"flowers":return "flower"
			"rabbit":return "cake" if d.hops>=5 else "heart"
			"bed":return ["night","quilt","dream","moon"][int(d.sleep)]
	if g.world.coast:return ISLAND[g.world.coast.districts[g.world.coast.sector()]]
	if g.world.zone=="city":return "city"
	if g.world.zone=="garage":return "bike" if g.world.car.biking else "car"
	return POINTS[int(g.p.get("typed",0))%POINTS.size()]

static func spelling(syllable):
	var result=""
	for c in syllable:
		var pos=VOWELS.find(c)
		result+=c.to_upper() if pos<0 else "AEIOU"[int(pos/4)]
	return result

static func content(id):
	var token=id.get_slice(".",1)
	if token.ends_with("+"):return PHRASES[token.trim_suffix("+")]
	return CARDS[token]

static func text(id):
	var code=id.get_slice(".",1)
	match id.get_slice(".",0):
		"memory":return code
		"sentence":return CARDS[code][2]
		_:return spelling(content(id)[1])

static func day(date):
	# Local calendar date interpreted at UTC midnight, including across DST.
	return int(Time.get_unix_time_from_datetime_string(date+"T00:00:00")/86400)

static func permitted(p,kind):
	var hidden=p.settings.get("hidden",[])
	if p.settings.get("no_class",false) or "symbol" in hidden or "typing" in hidden:return false
	if kind=="review":return "review" not in hidden
	if kind=="memory":return true
	if p.settings.get("letters",""):return false
	return (kind=="sentence" and "word" not in hidden) or (kind=="pinyin" and "pinyin" not in hidden)

static func available(p,id):
	if not permitted(p,id.get_slice(".",0)):return false
	var pool=p.settings.get("letters","")
	if pool:
		for c in text(id):
			if c not in pool:return false
	return true

static func due(p,date):
	if not permitted(p,"review"):return []
	var now=day(date)
	var all=p.get("notebook",{}).get("cards",{})
	var items=[]
	for id in all:
		if all[id].due<=now and available(p,id):items.append(id)
	items.sort_custom(func(a,b):return all[a].due<all[b].due if all[a].due!=all[b].due else all[a].step<all[b].step)
	# Older saves only have dated single-letter trials. Use the latest
	# completed occurrence per key, never a skipped sign or a demonstration.
	var seen={}
	for i in range(p.trials.size()-1,-1,-1):
		var t=p.trials[i]
		if t.skill!="symbol."+t.target or t.result not in ["independent","assisted"] or t.first_key==null:continue
		var id="memory."+t.target
		if seen.has(id) or all.has(id):continue
		seen[id]=true
		if t.day.length()==10 and t.day<date and available(p,id):items.append(id)
	return items

static func offer_review(p,date):
	var book=p.get("notebook",{})
	return book.get("review_day",-1)!=day(date) or book.get("today",0)<DAILY_AUTO

static func record(p,id,date,review,independent):
	var book=p.notebook
	var kind=id.get_slice(".",0)
	book[kind]=book.get(kind,0)+1
	if independent:book.independent=book.get("independent",0)+1
	if review:
		var now=day(date)
		book.today=book.get("today",0)+1 if book.get("review_day",-1)==now else 1
		book.review_day=now
		book.review=book.get("review",0)+1
		if independent:book.recalled=book.get("recalled",0)+1
	schedule(book,id,date,review,independent)

static func schedule(book,id,date,review=false,independent=false):
	var now=day(date)
	var prior=book.cards.get(id,{})
	# Optional extra practice cannot push tomorrow's review out of the queue.
	if prior and (not review or prior.due>now):return
	var step=mini(int(prior.get("step",0))+1,INTERVALS.size()-1) if review and independent else 0
	book.cards[id]={"due":now+INTERVALS[step],"step":step}

static func valid(book):
	if not book is Dictionary or not book.get("cards") is Dictionary:return false
	for k in book:
		if k=="cards":continue
		if k not in COUNTERS or not integer(book[k]):return false
	if book.get("today",0)>book.get("review",0) or book.has("today")!=book.has("review_day"):return false
	if book.get("recalled",0)>book.get("review",0) or book.get("recalled",0)>book.get("independent",0):return false
	var completed=book.get("memory",0)+book.get("sentence",0)+book.get("pinyin",0)
	if book.get("independent",0)>completed or book.get("review",0)>completed:return false
	for id in book.cards:
		if not valid_card(id):return false
		var card=book.cards[id]
		if not card is Dictionary or card.size()!=2 or not integer(card.get("due")) or not integer(card.get("step")) or card.step>=INTERVALS.size():return false
	return true

static func integer(n):
	return (n is int or n is float) and is_finite(n) and n>=0 and n<=1000000000 and floor(n)==n

static func valid_card(id):
	if not id is String or id.count(".")!=1:return false
	var kind=id.get_slice(".",0)
	var token=id.get_slice(".",1)
	if kind not in TYPES:return false
	if kind=="memory":
		if token.is_empty() or token.length()>3:return false
		for c in token:
			if c not in "ABCDEFGHIJKLMNOPQRSTUVWXYZ":return false
	elif kind=="pinyin" and token.ends_with("+"):
		if not PHRASES.has(token.trim_suffix("+")):return false
	elif not CARDS.has(token):return false
	return true
