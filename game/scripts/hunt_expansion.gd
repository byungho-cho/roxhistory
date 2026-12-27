extends RefCounted

const TITLES = preload("res://scripts/dawn158.gd").TITLES
const PRIZES = {15:"scraper",20:"burin",25:"pottery",30:"mill",35:"spindle",40:"needle"}
const NAMES = {"Shield":"방패병","Captain":"도끼 대장","Chief":"부족장","Archer":"궁병","Spearman":"창병","Weasel":"족제비","RedFox":"붉은여우","juvenile":"어린 수퇘지","adult":"큰 멧돼지","Wolf":"회색 늑대","ForestFox":"숲여우","Lynx":"스라소니","Tiger":"백두산 호랑이","Marten":"담비","BlackBear":"반달가슴곰","BrownBear":"불곰"}
const WINDOWS = {60:[12,13,14,14],55:[12,12,15],45:[14,15,19],50:[13,13,17],15:[20,26,35],20:[18,24,34],25:[20,26,36],30:[18,24,35],35:[20,26,36],40:[20,25,37]}
# Level, base meat, artwork, final HP, final basic, explicit special.
const CH5_FIRST := [12,13,13,14,14,13,14,14,15,13]
const CH5_LIMIT := [1,1,2,2,2,2,2,2,2,3]
const DATA = [
	[5,75,["Weasel","Weasel"],[430,430],[5,5],0],
	[5,80,["Weasel","RedFox"],[500,750],[6,8],0],
	[5,90,["Weasel","Weasel","RedFox"],[580,580,880],[6,6,8],0],
	[6,105,["RedFox","RedFox","Weasel"],[980,980,650],[9,9,7],0],
	[6,115,["adult"],[3850],[10],85],
	[6,105,["RedFox","Weasel","Weasel"],[1050,740,740],[9,7,7],0],
	[7,120,["juvenile","Weasel","Weasel"],[1620,800,800],[10,8,8],55],
	[7,135,["juvenile","RedFox","Weasel"],[1800,1220,850],[11,10,8],0],
	[8,155,["juvenile","RedFox","RedFox"],[1960,1320,1320],[12,11,11],0],
	[8,175,["Wolf"],[6800],[15],115],
	[10,275,["ForestFox","ForestFox"],[1350,1350],[12,12],0],
	[10,315,["ForestFox","Lynx"],[1500,2100],[13,17],0],
	[10,340,["ForestFox","ForestFox","Lynx"],[1580,1580,2250],[14,14,18],0],
	[11,375,["Lynx","Lynx","ForestFox"],[2450,2450,1730],[19,19,15],0],
	[11,415,["Wolf"],[8900],[23],170],
	[11,385,["ForestFox","ForestFox","Lynx"],[1850,1850,2650],[16,16,20],0],
	[12,430,["Lynx","Lynx"],[3600,3600],[23,23],0],
	[12,465,["Lynx","Lynx","ForestFox"],[3250,3250,2050],[24,24,17],0],
	[13,500,["Lynx","Lynx","ForestFox"],[3500,3500,2240],[26,26,18],0],
	[13,560,["Tiger"],[14800],[32],235],
	[15,460,["Marten","Marten"],[2600,2600],[22,22],0],
	[15,500,["Marten","BlackBear"],[2750,5000],[24,30],0],
	[15,535,["Marten","Marten","BlackBear"],[2900,2900,5400],[25,25,32],0],
	[16,580,["BlackBear","Marten","Marten"],[6350,3150,3150],[36,27,27],0],
	[16,640,["Tiger"],[19425],[44],305],
	[16,595,["Marten","Marten","BlackBear"],[3350,3350,6600],[28,28,37],0],
	[17,690,["BlackBear","BlackBear"],[7850,7850],[40,40],0],
	[17,735,["BlackBear","BlackBear","Marten"],[7300,7300,3850],[41,41,31],0],
	[18,815,["BlackBear","BlackBear","Marten"],[8400,8400,4200],[45,45,34],0],
	[18,900,["BrownBear"],[33220],[62],460],
	# Chapter 5: explicit per-enemy special damage.
	[18,815,["Spearman"],[21000],[50],[100]],
	[18,850,["Spearman","Shield"],[12500,15000],[50,42],[106,90]],
	[18,885,["Spearman","Spearman","Shield"],[9500,9500,13000],[54,54,44],[112,112,95]],
	[18,925,["Shield","Spearman","Spearman"],[16000,9500,9500],[47,57,57],[105,120,120]],
	[18,1010,["Captain"],[46000],[67],[205]],
	[19,1040,["Spearman","Spearman","Shield"],[11500,11500,17500],[61,61,50],[128,128,111]],
	[19,1080,["Shield","Shield"],[21100,21100],[53,53],[118,118]],
	[19,1120,["Shield","Shield","Archer"],[17500,17500,11000],[56,56,66],[123,123,140]],
	[19,1160,["Shield","Shield","Archer"],[17000,17000,10800],[60,60,71],[131,131,150]],
	[20,1275,["Chief"],[66000],[85],[330]],
	# Asadal approach. Only playable stages belong to the save catalogue.
	[20,1020,["Spearman"],[21200],[68],[142]],
	[20,1050,["Archer"],[21400],[72],[158]],
	[21,1090,["Spearman","Archer"],[16200,15600],[73,78],[158,170]],
	[21,1130,["Spearman","Spearman","Archer"],[6100,7400,14900],[75,75,80],[165,165,180]],
	[22,1310,["Captain"],[73000],[100],[325]],
	[22,1190,["Archer","Archer"],[19800,15800],[86,86],[192,192]],
	[22,1240,["Spearman","Spearman","Archer"],[4900,13200,15800],[83,83,89],[180,180,205]],
	[23,1290,["Spearman","Archer","Archer"],[13400,14400,13400],[88,95,95],[195,218,218]],
	[23,1340,["Spearman","Spearman","Archer"],[11900,16500,16200],[93,93,102],[206,206,230]],
	[23,1580,["Chief"],[101000],[128],[460]],
]

static func caption(n:int)->String:
	var ch:=ceili(n/10.)
	return "%d-%d. %s"%[ch,(n-1)%10+1,TITLES[ch-1]]

static func encounter(n:int)->Dictionary:
	var data:Array=DATA[n-11]
	var chapter:=ceili(n/10.)
	var slot:=(n-1)%10+1
	var boss:=WINDOWS.has(n)
	var types: Array=data[2].duplicate()
	var roles: Array=[]
	var dangerous: Array=[]
	for i in types.size():
		var kind:String=types[i]
		var special:=boss or (chapter==6 and kind=="Archer") or kind in ["Spearman","Shield"] or kind=="juvenile" or (kind=="RedFox" and n in [12,13,14,19]) or kind=="Lynx" or (kind=="BlackBear" and n!=36)
		if special:dangerous.append(i)
		roles.append("adult" if boss else ("juvenile" if special else "forest"))
	var schedule:Array=WINDOWS.get(n,[20,20,30])
	var limit := (3 if slot==10 else 2) if boss else (1 if n==26 else dangerous.size())
	if n in range(56,60):
		schedule=[[12,12,13],[13,12,13],[12,13,14],[12,12,13]][n-56]
		limit=3 if n==59 else 2
	elif n==60:
		limit=4
	elif n==55:
		limit=3
	elif chapter==6:
		schedule=[12,14,18] if slot<=2 else ([12,12,12] if slot==3 else [13,14,16])
		limit=1 if slot<=2 else 2
	if chapter==5:
		limit=CH5_LIMIT[slot-1]
		if not boss:schedule=[CH5_FIRST[slot-1],20,30]
	return {"number":n,"chapter":chapter,"key":"ch%d-%02d"%[chapter,slot],"party":["han","uram","saebom"],"prey":roles,"forest_species":types,"prey_level":data[0],"enemy_skill":"chapter_special","lesson":"","rank":"finalboss" if slot==10 else ("midboss" if boss else "normal"),"seconds":(100 if slot==10 else (80 if boss else 60)) if n<=50 else (150 if slot==10 else (120 if boss else 90)),"base_meat":data[1],"dangerous":dangerous,"schedule":schedule,"charges":limit}

static func stats(n:int,i:int)->Dictionary:
	var row:Array=DATA[n-11]
	var hp:int=row[3][i]
	const BOSS_HP_151:={35:18100,40:26576,45:35200,50:52800}
	hp=BOSS_HP_151.get(n,hp)
	# Keep the first spear encounter. Use a shared group budget to retain enemy HP ratios.
	const CH5_HP_PERCENT:=[100,82,72,68,100,66,67,55,59,100]
	if n>=41 and n<=50 and n%5!=0:
		hp=maxi(1,roundi(hp*CH5_HP_PERCENT[n-41]/100.))
	var atk:int=row[4][i]
	# No extra multiplier for telegraphs without a dedicated damage value.
	var special:int=row[5][i] if row[5] is Array else row[5] if row[5]>0 else (55 if row[2][i]=="juvenile" else atk)
	return preload("res://scripts/hunt_early_curve.gd").tune(n,{"level":row[0],"hp":hp,"attack":atk,"skill":special,"power":hp+atk*10})
