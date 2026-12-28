extends RefCounted

const Playback = preload("res://scripts/chapter_record_playback.gd")
const Film = preload("res://scripts/forest_film.gd")
const Dawn = preload("res://scripts/dawn158.gd")
const Codex = preload("res://scripts/relic_codex.gd")
# Bibliography only. No third-party photos, outlines or tiles are bundled.
const REVIEW_DATE = "2026-12-28"
const SOURCES = {
	"bowl":"https://www.museum.go.kr/MUSEUM/contents/M0502000000.do?relicId=1917&schM=view&searchId=search",
	"river":"https://contents.history.go.kr/front/tg/print.do?levelId=tg_001_0320&treeId=&whereStr=",
	"pre":"https://contents.history.go.kr/front/ta/view.do?levelId=ta_h71_0030",
	"amsa":"https://www.heritage.go.kr/heri/cul/culSelectDetail.do?ccbaAsno=02670000&ccbaBcode=01&ccbaCpno=1331102670000&ccbaCtcd=11&ccbaGcode=CA&ccbaKdcd=13&ccbaMcode=01&culPageNo=1&header=div&pageNo=1_1_4_0&sngl=Y",
	"stele":"https://vcm.museum.go.kr/MUSEUM/contents/M0201030500.do?relicId=29932&schM=view&showHallId=760",
	"fall":"https://contents.history.go.kr/front/ta/print.do?levelId=ta_e21_0010_0020_0040",
	"dongsam":"https://heritage.go.kr/heri/cul/culSelectDetail.do?ccbaAsno=0002660000000&ccbaCpno=1332102660000&ccbaCtcd=21&ccbaKdcd=13&pageNo=1_1_1_0",
	"jeongok":"https://www.heritage.go.kr/heri/cul/culSelectDetail.do?ccbaCpno=1333102680000&pageNo=1_1_2_0",
	"ganghwa":"https://www.heritage.go.kr/heri/cul/culSelectDetail.do?ccbaAsno=0000320000000&ccbaCpno=2332300320000&ccbaCtcd=23&ccbaKdcd=23&pageNo=1_1_1_0",
	"pungnap":"https://www.heritage.go.kr/heri/html/HtmlPage.do?pageNo=5_5_1_1&pg=%2Fcul%2FcultureEasySub01_03.jsp",
	"gaya":"https://www.heritage.go.kr/heri/cul/culGuidePostDetail.do?ccbaCpno=1333803410000&ccgbGbtype=IND&ccgbGbtypeNo=3&pageNo=1_5_0_0",
	"wiman":"https://contents.history.go.kr/mobile/ta/view.do?levelId=ta_p31r_0130_0020",
	"south":"https://contents.history.go.kr/front/hm/view.do?levelId=hm_009_0050",
	"war":"https://contents.history.go.kr/front/kc/printViewPopup.do?levelId=kc_i101220",
}
const ERAS = ["선사","고조선","삼국·가야","남북국","고려","조선","근현대","2020"]
const JUMPS = [-4000,-194,475,698,918,1392,1897,2020]
# Editorial intervals for the slider, not dates of continuous occupation.
# Start, end, era, event, reference, sites, territorial context.
const FRAMES = [
	[-300000,-10000,0,"한탄강의 뗀석기","jeongok",["jeongok"],""],
	[-4000,-3000,0,"강과 바다의 정착 생활","pre",["amsa","dongsam"],""],
	[-194,-109,1,"위만조선의 성립","wiman",["ganghwa"],"고조선  ·  중심지 추정"],
	[-108,-108,1,"고조선의 멸망","wiman",["fall"],"왕검성 위치 미확정"],
	[414,414,2,"광개토대왕릉비 건립","stele",["jian","pungnap","gaya"],"고구려  ·  국내성 일대"],
	[415,426,2,"청동 그릇에 새긴 을묘년","bowl",["gyeongju","jian","pungnap","gaya"],"고구려와 신라의 교류"],
	[427,474,2,"고구려의 평양 천도","south",["pungnap","gaya","gyeongju"],"고구려  ·  평양으로 천도"],
	[475,550,2,"한성 함락","south",["pungnap","gyeongju","gaya"],"한강 유역  ·  고구려 남진"],
	[551,552,2,"한강 유역으로 진출","river",["han","gyeongju"],"상류 신라  ·  하류 백제"],
	[553,561,2,"신라의 한강 유역 확보","river",["han","gyeongju"],"한강 상·하류  ·  신라"],
	[562,659,2,"대가야의 멸망","river",["gyeongju"],"신라  ·  대가야 병합"],
	[660,667,2,"백제의 멸망","fall",["gyeongju"],"나당 연합군  ·  사비 함락"],
	[668,675,2,"고구려의 멸망","fall",["gyeongju"],"나당 연합군  ·  평양 함락"],
	[676,676,2,"기벌포 전투","war",["gyeongju"],"신라  ·  나당 전쟁 종결"],
]
# Map units on the existing painted terrain are regional anchors, never survey coordinates.
# Name, map label, anchor, context, related chapters, artifact id, source, unlock floor.
const SITES = {
	"jeongok":["연천 전곡리 유적","전곡리",Vector2(978,510),"한탄강 가에 남은 구석기인의\n돌 도구를 만나 보세요.",[1,2],"handaxe","jeongok",1],
	"amsa":["서울 암사동 유적","암사동",Vector2(1003,554),"한강 기슭에 움집을 짓고 살던\n신석기인들의 마을입니다.",[3],"pottery","amsa",1],
	"dongsam":["부산 동삼동 패총","동삼동",Vector2(1172,718),"조개껍데기가 쌓인 층에서\n바닷가의 생활을 읽어 보세요.",[3,4],"","dongsam",1],
	"ganghwa":["강화 부근리 점골 고인돌","강화",Vector2(950,545),"청동기 장례 문화의 흔적입니다.\n고조선의 국경을 뜻하지 않아요.",[5,6,7,8],"","ganghwa",5],
	"fall":["왕검성의 함락","",null,"왕검성과 패수의 위치에는\n여러 견해가 남아 있습니다.",[8],"","wiman",5],
	"pungnap":["서울 풍납동 토성","풍납동",Vector2(1002,555),"한강변에 흙을 다져 쌓은 성으로\n한성기 백제의 흔적이 남아 있어요.",[10,13],"","pungnap",10],
	"han":["한강 유역과 삼국","한강",Vector2(1002,555),"551년과 553년의 세력 변화를\n비교해 보세요.",[13],"","river",13],
	"gyeongju":["경주 호우총","경주",Vector2(1195,648),"신라의 무덤에서 고구려 왕의\n이름이 새겨진 그릇이 나왔어요.",[11,13],"bowl","bowl",11],
	"jian":["광개토대왕릉비","",null,"지안에 세워진 비와 그 글자를\n종이에 옮긴 탁본을 구별해요.",[9,13],"rubbing","stele",9],
	"gaya":["김해 대성동 고분군","김해",Vector2(1134,710),"김해의 언덕에 남은 무덤에서\n가야의 문화를 살펴보세요.",[12],"","gaya",12],
}
# Separate dated object, place of discovery/original and repository. No guessed findspots.
const OBJECTS = {
	"handaxe":["주먹도끼","구석기 시대","연천 전곡리 일대","개별 소장품 미지정","jeongok"],
	"pottery":["빗살무늬 토기","신석기 시대","서울 암사동 일대","개별 소장품 미지정","amsa"],
	"bowl":["광개토대왕명 호우","명문 415년","경주 호우총","국립중앙박물관 신수120","bowl"],
	"rubbing":["광개토대왕릉비 탁본","비 414년 · 탁본 1889년","원비는 중국 지안","국립중앙박물관 탁본","stele"],
}
# Only reviewed polygons in terrain coordinates can enter the display layer.
const TERRITORIES = {}

static func frame(y:int)->Array:
	for f in FRAMES:
		if y>=f[0] and y<=f[1]:return f
	return []

static func step(y:int,d:int)->int:
	var n=clampi(y+d,FRAMES[0][0],2020)
	return d if n==0 else n

static func label(y:int)->String:
	return ("기원전 "+("약 " if y<=-3000 else "") if y<0 else "")+str(absi(y))+"년"

static func available(model,id:String)->bool:
	var s=model.state
	var n=SITES[id][7]
	if n==1:return s.get("region","")==id or s.get("dawn158",{}).get(id,false)==true
	if n==5:return model.era_phase()=="done" or s.get("hunt_ch1_completed",{}).get("ch5-01",false)
	return int(s.get("hunt_entered_chapter",1))>=n

static func media(s:Dictionary,n:int,ending:bool)->Dictionary:
	if n<1 or n>44:return {}
	var record={"chapter":n,"ending":ending,"status":"미제작","video":"","mix":""}
	if n>30:return record
	record.video=Playback.video_path(n,ending)
	record.mix=Playback.chapter_mix_path(n,ending)
	var wins=s.get("hunt_ch1_completed",{})
	var open=Codex._record_found(s) if n==1 else Film.offered(s,n) or wins.get("ch%d-01"%n,false)
	if ending:
		open=s.get("dawn158",{}).get("end"+str(n),false) or wins.get("ch%d-10"%n,false)
	record.status="잠김"
	if open:
		record.status="재생"
		if not Playback.Packs.ready_for(n):record.status="다운로드 필요"
		for path in [record.video,record.mix]:
			if not FileAccess.file_exists(path) and not ResourceLoader.exists(path):record.status="다운로드 필요"
	return record
