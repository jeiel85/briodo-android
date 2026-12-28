#!/usr/bin/env bash
# 에뮬레이터에서 릴리스 APK를 켜 할 일을 하나 적고, 다시 켜도 남아 있는지 본다. 화면은 shots/에 남긴다.
set -euo pipefail
PKG=app.briodo
mkdir -p shots
APK=build/app/outputs/flutter-apk/app-release.apk
adb install -r $APK
adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
# 광고 식별자 권한은 라이브러리가 다시 들여올 수 있다.
adb shell dumpsys package $PKG > shots/package.txt
if grep -qE "permission.AD_ID|ACCESS_ADSERVICES" shots/package.txt; then echo "::error::광고 식별자 권한이 들어 있습니다"; exit 1; fi
adb logcat -c

shot() { adb exec-out screencap -p > "shots/$1.png"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml > /dev/null && adb exec-out cat /sdcard/ui.xml; }
# 화면 읽기 이름(content-desc)이 $1로 시작하는 것을 누른다. 없으면 30초까지 기다린다.
tap() {
  for _ in $(seq 1 15); do
    local at
    at=$(dump | python3 -c '
import re,sys,html
want=sys.argv[1]
for n in re.findall(r"<node [^>]*>", sys.stdin.read()):
    a=dict(re.findall(r"([\w-]+)=\"([^\"]*)\"", n))
    names=[html.unescape(a.get(k,"")) for k in ("content-desc","text","hint")]
    if any(x.startswith(want) for x in names):
        x1,y1,x2,y2=map(int,re.findall(r"\d+",a["bounds"])); print((x1+x2)//2,(y1+y2)//2); break
' "$1" || true)
    if [ -n "$at" ]; then adb shell input tap $at; sleep 2; return; fi
    sleep 2
  done
  echo "::error::화면에서 '$1'을(를) 찾지 못했습니다"; shot missing; dump > shots/missing.xml; exit 1
}
# 예약된 알림이 있는지 본다.
alarm() {
  for _ in $(seq 1 10); do
    adb shell dumpsys alarm > shots/alarm.txt
    if grep -q "$PKG/com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" shots/alarm.txt; then return; fi
    sleep 2
  done
  echo "::error::$1"; adb logcat -d > shots/logcat.txt; exit 1
}
launch() { adb shell am start -W -n $PKG/.MainActivity "$@" > /dev/null; sleep 8; }

launch; shot 1-onboarding
tap "Get started"; shot 2-day
tap "New item"
adb shell input text "Dentist%stomorrow%s3pm"; sleep 2; shot 3-compose
tap "Reminder"; tap "At time"; shot 3-reminder
tap "Add for Tomorrow 15:00"; shot 4-added
alarm "알림을 켜고 할 일을 적었는데 예약되지 않았습니다"
tap "Calendar"; shot 5-calendar
tap "Library"; shot 6-library
adb shell am force-stop $PKG
launch; tap "Library"; shot 7-after-restart
dump > shots/after-restart.xml
grep -q "Dentist" shots/after-restart.xml || { echo "::error::다시 켠 뒤 할 일이 사라졌습니다"; exit 1; }
# 홈 위젯의 + 버튼이 보내는 링크
adb shell am force-stop $PKG
launch -a es.antonborri.home_widget.action.LAUNCH -d briodo://add; shot 8-widget-add
dump > shots/widget-add.xml
grep -q "Add for Today" shots/widget-add.xml || { echo "::error::위젯의 +가 입력창을 열지 않았습니다"; exit 1; }
# 설정 맨 아래의 방침 링크가 앱 밖에서 열리는지
adb shell am force-stop $PKG
launch; tap "Settings"
for _ in 1 2 3 4 5 6; do adb shell input swipe 540 1900 540 500 200; done; sleep 1
tap "Privacy policy"; sleep 3; shot 9-policy
adb shell dumpsys activity activities > shots/activities.txt
if grep -m1 topResumedActivity shots/activities.txt | grep "$PKG/"; then echo "::error::방침 링크가 열리지 않았습니다"; exit 1; fi
# 업데이트하면 예약이 지워지고, 알림 라이브러리가 저장해 둔 내용을 읽어 다시 건다.
adb install -r $APK
alarm "업데이트 뒤 알림이 다시 예약되지 않았습니다"
adb logcat -d > shots/logcat.txt
if grep -E "FATAL EXCEPTION|E/flutter|MissingPluginException" shots/logcat.txt; then echo "::error::로그에 오류가 있습니다"; exit 1; fi
