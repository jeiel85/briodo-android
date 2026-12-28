#!/usr/bin/env bash
# old.apk에 할 일을 적고 new.apk로 덮어 설치한 뒤, 저장된 내용과 화면에 그대로 있는지 본다. 화면은 shots/에 남긴다.
set -euo pipefail
PKG=app.briodo
mkdir -p shots
adb root > /dev/null; adb wait-for-device

shot() { adb exec-out screencap -p > "shots/$1.png"; }
dump() { adb shell uiautomator dump /sdcard/ui.xml > /dev/null && adb exec-out cat /sdcard/ui.xml; }
fail() { echo "::error::$1"; shot failed; dump > shots/failed.xml || true; adb logcat -d > shots/logcat.txt; exit 1; }
# 이름이 $1로 시작하는 것을 누른다. '+'는 옛 버전에 이름이 없어, 화면 아래쪽의 이름 없는 버튼을 찾는다.
tap() {
  for _ in $(seq 1 15); do
    local at
    at=$(dump | python3 -c '
import re,sys,html
want=sys.argv[1]
for n in re.findall(r"<node [^>]*>", sys.stdin.read()):
    a=dict(re.findall(r"([\w-]+)=\"([^\"]*)\"", n))
    names=[html.unescape(a.get(k,"")) for k in ("content-desc","text","hint")]
    x1,y1,x2,y2=map(int,re.findall(r"\d+",a["bounds"]))
    hit=any(x.startswith(want) for x in names) if want!="+" else (
        a.get("clickable")=="true" and not any(names) and y1>1900 and x2-x1<400)
    if hit: print((x1+x2)//2,(y1+y2)//2); break
' "$1" || true)
    if [ -n "$at" ]; then adb shell input tap $at; sleep 2; return; fi
    sleep 2
  done
  fail "화면에서 '$1'을(를) 찾지 못했습니다"
}
launch() { adb shell am start -W -n $PKG/.MainActivity > /dev/null; sleep 8; }
# 저장된 할 일을 id 순서로 뽑는다.
saved() {
  adb exec-out cat /data/data/$PKG/shared_prefs/FlutterSharedPreferences.xml | python3 -c '
import sys,json,xml.etree.ElementTree as E
raw=[s.text for s in E.fromstring(sys.stdin.buffer.read()) if s.get("name")=="flutter.todos.local.v1"]
for t in sorted(json.loads(raw[0]) if raw else [], key=lambda t:t["id"]):
    print(json.dumps({k:t.get(k) for k in ("id","text","date","time","tags","priority","completed")}, ensure_ascii=False))
'
}

adb install old.apk
adb shell pm grant $PKG android.permission.POST_NOTIFICATIONS
launch; shot 1-old-start
tap "Skip"
for text in "Dentist%s#health" "Groceries%s!!"; do
  tap "+"; adb shell input text "'$text'"; sleep 2; shot 2-old-compose
  tap "할 일 추가"
done
shot 3-old-list
adb shell am force-stop $PKG
saved | tee shots/before.txt
[ "$(wc -l < shots/before.txt)" = 2 ] || fail "옛 버전에 할 일 두 개가 저장되지 않았습니다"

adb install -r new.apk
adb logcat -c
launch; shot 4-new-start
tap "Library"; shot 5-new-library
dump > shots/library.xml
for text in Dentist Groceries; do grep -q "$text" shots/library.xml || fail "업데이트 뒤 '$text'이(가) 보이지 않습니다"; done
tap "New item"; adb shell input text "After%supdate"; sleep 2
tap "Add"; shot 6-new-added
adb shell am force-stop $PKG
saved | tee shots/after.txt
if grep -vxFf shots/after.txt shots/before.txt; then fail "옛 할 일의 내용이 달라졌습니다"; fi
[ "$(wc -l < shots/after.txt)" = 3 ] || fail "업데이트 뒤 새 할 일이 저장되지 않았습니다"
adb logcat -d > shots/logcat.txt
if grep -E "FATAL EXCEPTION|E/flutter|MissingPluginException" shots/logcat.txt; then fail "로그에 오류가 있습니다"; fi
echo "업데이트 뒤에도 할 일이 그대로입니다"
