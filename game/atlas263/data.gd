extends RefCounted
const MAP = {
 "eras": [
  "선사시대",
  "고조선",
  "삼국과 가야",
  "남북국",
  "고려",
  "조선",
  "근현대"
 ],
 "ids": [
  [
   "jeongok",
   "amsa",
   "dongsam"
  ],
  [
   "asadal"
  ],
  [
   "goguryeo",
   "baekje",
   "silla"
  ],
  [
   "balhae",
   "unified_silla"
  ],
  [
   "goryeo"
  ],
  [
   "joseon"
  ],
  [
   "modern"
  ]
 ],
 "sites": [
  [
   [
    "전곡리",
    "jeongok",
    978,
    510,
    -194,
    -75,
    "구석기 시대",
    "한탄강 가에 남은",
    "사냥과 채집의 흔적"
   ],
   [
    "암사동",
    "amsa",
    1003,
    554,
    172,
    -24,
    "신석기 시대",
    "한강 기슭에 나무를 모아",
    "첫 움집을 지은 사람들"
   ],
   [
    "동삼동",
    "dongsam",
    1172,
    718,
    -176,
    24,
    "신석기 시대",
    "조개더미에 남은",
    "바닷가 마을의 이야기"
   ]
  ],
  [
   [
    "고조선",
    36,
    922,
    414,
    -186,
    -47,
    "아사달",
    "청동에 새긴 나라의 시작",
    "여러 마을이 하나로 모이다"
   ]
  ],
  [
   [
    "고구려",
    40,
    949,
    258,
    -182,
    -35,
    "졸본",
    "산과 강을 품은 터전",
    "주몽의 새로운 시작"
   ],
   [
    "백제",
    41,
    1002,
    555,
    -187,
    7,
    "위례성",
    "한강을 따라 열린 길",
    "온조가 세운 나라"
   ],
   [
    "신라",
    42,
    1195,
    648,
    146,
    -53,
    "서라벌",
    "들녘에 모인 여섯 마을",
    "새로운 나라의 첫걸음"
   ]
  ],
  [
   [
    "발해",
    48,
    1122,
    153,
    -170,
    30,
    "북녘의 나라",
    "드넓은 대륙을 향해",
    "고구려의 뒤를 잇다"
   ],
   [
    "신라",
    47,
    1195,
    648,
    -182,
    -12,
    "서라벌",
    "바닷길을 따라",
    "더 넓은 세상으로"
   ]
  ],
  [
   [
    "고려",
    49,
    952,
    519,
    -179,
    -30,
    "개경",
    "다시 하나로 모인 땅",
    "청자에 비친 고려의 빛"
   ]
  ],
  [
   [
    "조선",
    51,
    997,
    550,
    -176,
    -48,
    "한양",
    "한강 북쪽에 자리 잡은 도읍",
    "한양에서 펼친 새 세상"
   ]
  ],
  [
   [
    "근현대",
    "cards",
    997,
    550,
    -178,
    -38,
    "서울",
    "한강을 따라 이어지는",
    "오늘의 발자취"
   ]
  ]
 ],
 "raw": [
  0,
  800,
  1270,
  1672
 ],
 "screen": [
  0,
  844,
  1171,
  1672
 ],
 "opacity": [
  0,
  0.51,
  0.52,
  0.36,
  0.36,
  0.36,
  0.36
 ],
 "gaya": [
  1092,
  701
 ]
}
const ART = {
	"terrain": "res://atlas263/terrain.png",
	"compass": "res://atlas263/compass.png",
	"panel36": "res://atlas263/panel36.png",
	"panel40": "res://atlas263/panel40.png",
	"panel41": "res://atlas263/panel41.png",
	"panel42": "res://atlas263/panel42.png",
	"panel47": "res://atlas263/panel47.png",
	"panel48": "res://atlas263/panel48.png",
	"panel49": "res://atlas263/panel49.png",
	"panel51": "res://atlas263/panel51.png",
	"paneljeongok": "res://atlas263/paneljeongok.png",
	"panelamsa": "res://atlas263/panelamsa.png",
	"paneldongsam": "res://atlas263/paneldongsam.png",
	"panelcards": "res://atlas263/panelcards.png",
	"pinjeongok0": "res://atlas263/pinjeongok0.png",
	"pinjeongok1": "res://atlas263/pinjeongok1.png",
	"pinamsa0": "res://atlas263/pinamsa0.png",
	"pinamsa1": "res://atlas263/pinamsa1.png",
	"pindongsam0": "res://atlas263/pindongsam0.png",
	"pindongsam1": "res://atlas263/pindongsam1.png",
	"pin360": "res://atlas263/pin360.png",
	"pin361": "res://atlas263/pin361.png",
	"pin400": "res://atlas263/pin400.png",
	"pin401": "res://atlas263/pin401.png",
	"pin410": "res://atlas263/pin410.png",
	"pin411": "res://atlas263/pin411.png",
	"pin420": "res://atlas263/pin420.png",
	"pin421": "res://atlas263/pin421.png",
	"pin480": "res://atlas263/pin480.png",
	"pin481": "res://atlas263/pin481.png",
	"pin470": "res://atlas263/pin470.png",
	"pin471": "res://atlas263/pin471.png",
	"pin490": "res://atlas263/pin490.png",
	"pin491": "res://atlas263/pin491.png",
	"pin510": "res://atlas263/pin510.png",
	"pin511": "res://atlas263/pin511.png",
	"pincards0": "res://atlas263/pincards0.png",
	"pincards1": "res://atlas263/pincards1.png",
	"area1": "res://atlas263/area1.png",
	"area2": "res://atlas263/area2.png",
	"area3": "res://atlas263/area3.png",
	"area4": "res://atlas263/area4.png",
	"area5": "res://atlas263/area5.png",
	"area6": "res://atlas263/area6.png",
	"decor": "res://atlas263/decor.png",
}
