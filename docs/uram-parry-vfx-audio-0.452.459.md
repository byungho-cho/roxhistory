# 1-5 실험실 성공 패링 연출·음원 v1 — 0.452.459

## 원본과 범위
사용자 승인: `E:/shared-handoff/design/00108-202612082009-우람_패링_성공연출/03_개발_패치_지시문_v1.md`. 적용 원본의 성공 draw 변경 구간만 병합했다. 원본은 design에 보존하고 촬영 스크립트·실험실 HP/피해 설정은 이식하지 않았다.

- `uram_res072.gd`의 신규 경로는 `lab_contact_counter_v1=false` 기본값이다. 1-5 실험실의 install_lab_rules에서만 켠다. 본편 기존 draw/일반 궁극기 코드는 유지한다.
- 접촉 t=0 은백색 접점광, +0.07~0.16초 소멸. 진각은 낮은 밝기로 버틴 뒤 기존 PARRY_SHOVE +0.30 게임 초에 발광·포효·오로라·주황 파동을 강화한다. 색·크기·속도는 인계 원본 구간 그대로다.
- `uram_combat_effects.gd`는 기본 false인 실험실 전용 억제 설정을 추가했다. 패링 준비 상태의 선행 campaign_uram_ground만 제외하고, 일반 궁극기 slam의 기존 ground는 유지한다. 본편은 원래 큐 조건이다.
- `d0108_parry_lab_audio.gd`는 기존 HuntAudio를 확장해 실험실에만 사용한다. 실제 성공 확인된 campaign_uram_parry에서 Contact-Chang을 한 번, percentage_counter/counter_applied가 함께 확인된 campaign_uram_counter에서 Orange-Counter를 한 번 재생한다. 일반 궁극기 counter는 부모의 원래 음원 경로다. 공유 큐의 전역 파일 치환은 하지 않는다.
- 두 파일은 48kHz 모노 PCM16 원본 바이트와 동일하게 `game/assets/audio/uram-parry-lab/v1/`에 저장했다. 길이 0.27/0.43초, 재생 -6dB, Combat 버스. 음소거·일시정지·종료·재시작 때 정지하고 동일 성공 알림은 중복 재생하지 않는다. 음원 전체 가속·추가 합성·유료 생성 없음. 카탈로그·결정 이력에 출처/해시/범위를 함께 기록했다.

## 유지한 전투 계약
`hunt_duel_local_squad.gd`, 카탈로그, 입력 경계, SP, 피해/스턴 계산 코드는 변경하지 않았다. 0.452.458의 일반/조기 5%·3초, 성공 10%·5초, 실제 피격 기존 피해와 약 1초 넉다운, 미입력/불가 입력 무소모를 유지한다. 반격 지연은 기존 게임 시간 0.30초이며 일반 궁극기 템포 1.3으로 나누지 않는다. 새 피해 타이머나 성공 판정을 추가하지 않았다. 본편 모션·음원도 기본 경로다.

## 내부 검수
- `d0108_parry_vfx_audio.gd`: 1X/2X 연출·음원 41건 통과. 접촉과 반격 0.30초 간격(고정 1/120초 스텝 오차), 지정 WAV·-6dB·단발 재생, 선행 ground 없음, 이전 패링음과 중첩 없음, 일반 궁극기 원래 counter/ground 유지, 실패·미입력·음소거에서 성공음 없음, 본편 기본 설정 비활성.
- `d0109_parry_rules.gd`: 네이티브 87건 통과. 기존 경계·5%/10%·3초/5초·SP·늦음/미입력/빗나감·넉다운·61초 지속 및 본편 고정 피해/제한 유지.
- `d0109_parry_lab_flow.gd`: 네이티브 10건 통과. 실제 lab 진입/1X/2X 비율/재시작/비활성 정지/저장 보존.
- 네이티브 게임 출력 영상: `E:/RoxHistory/Renders/Uram-Parry-Vfx-459/parry-lab-vfx-audio-1x-2x.mp4`. 재현용 SP 3칸·돌진·거리를 설정한 실제 실험실 영상이다. 1X 일반→성공→조기→미입력, 이어 2X 같은 순서. 실제 버튼 입력·인게임 오디오를 녹화하며 별도 더빙 믹스로 대체하지 않는다. 촬영 조건은 배포 설정에 넣지 않았다.
- 폴드 실물 및 Android 설치 실행은 미검수. 기존 종료 ObjectDB/resources 정리 경고는 게임 중 스크립트 오류와 구분한다. 빌드 성공은 전체 플레이 승인이나 실기 청취 승인을 뜻하지 않는다.

## 산출물
Android 0.452.459 / native versionCode 460, 풀 기준 0.452.452 유지. 배포·서명·차이 업데이트 검증은 저장소 루트 build의 qa/deployment/postpublish-verification-0.452.459.json을 기준으로 한다. Windows 배포나 공유 폴더 사본은 만들지 않는다.
