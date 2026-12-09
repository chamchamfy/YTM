User="User-Agent: Mozilla/5.0 (Linux; Android 14; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/119.0.0.0 Mobile Safari/537.36"
UA="Mozilla/5.0 (Linux; Android 14; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/134.0.6998.39 Mobile Safari/537.36"
Xem() { curl -sLNG -A "$UA" --connect-timeout 20 "$1"; }
Taive() { curl -sL -A "$UA" --connect-timeout 20 "$1" -o "$2"; }
czip() { [ -n "$(unzip -t $1 | grep 'No errors')" ] && echo "FILE: ${1##*/} OK" || echo "- Lỗi file ${1##*/}"; }
lib1="lib/morphe-desktop.jar"
lib2="lib/morphe-patches.jar"
KN="$HOME/.github/Tools/cc.keystore"
KA="cc_alias"
KP="chamchamfy"
R='MorpheApp'
pbsta() {
PV1=$(Xem https://api.github.com/repos/$R/$1/releases/latest | grep -oPm1 '"tag_name":\s*"v\K[^"]+')
PV2="https://github.com/$R/$1/releases/download/v${PV1}/$2-${PV1}$4.$3"
echo "-Url: $PV2"
wget -q -U "$UA" "$PV2" -O "lib/$1.jar" || Taive "$PV2" "lib/$1.jar"
czip "lib/$1.jar";
}
pbdev() {
PV1=$(Xem https://api.github.com/repos/$R/$1/releases | grep -oPm1 '"tag_name":\s*"v\K[^"]+' | grep -m1 "\-dev")
PV2="https://github.com/$R/$1/releases/download/v${PV1}/$2-${PV1}$4.$3"
echo "- Url: $PV2"
wget -q -U "$UA" "$PV2" -O "lib/$1.jar" || Taive "$PV2" "lib/$1.jar"
czip "lib/$1.jar";
}
tapkm() {
PV1=$(Xem https://api.github.com/repos/tanishqmanuja/apkmirror-downloader/releases/latest | grep -oPm1 '"tag_name":\s*"v\K[^"]+')
PV2="https://github.com/tanishqmanuja/apkmirror-downloader/releases/download/v${PV1}/apkmd"
echo "-Tải APKMD: $PV2"
wget -q -U "$UA" "$PV2" -O "$HOME/.github/apkmd" || Taive "$PV2" "$HOME/.github/apkmd"
checkfile "$HOME/.github/apkmd"
chmod +x $HOME/.github/apkmd;
}

taiyt() {
  local ver="${1:-$VER}" dir="${2:-$LUU}"
  [ -z "$ver" ] || [ -z "$dir" ] && { echo "❌ Thiếu VER hoặc LUU."; return 1; }
  command -v wget >/dev/null 2>&1 && python3 -c "import bs4" 2>/dev/null || {
    echo "❌ Cần wget và python3-bs4 (beautifulsoup4)."; return 1; }

  local ua="${UA:-${User#User-Agent:}}"
  ua="${ua# }"
  [ -z "$ua" ] && ua="Mozilla/5.0 (Linux; Android 14; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/134.0.6998.39 Mobile Safari/537.36"

  mkdir -p "$dir"

  YT_VER="$ver" YT_DIR="$dir" YT_UA="$ua" python3 - << 'EOF'
import os, re, subprocess, sys, time, zipfile
from urllib.parse import urljoin
from bs4 import BeautifulSoup

ver, out_dir, ua = os.environ["YT_VER"].strip(), os.environ["YT_DIR"].strip(), os.environ["YT_UA"].strip()
base = "https://www.apkmirror.com"
app_url = f"{base}/apk/google-inc/youtube/"
slug = re.sub(r"[^a-zA-Z0-9]+", "-", ver).strip("-")

def wget_out(url, ref=None, dest=None, timeout=30, tries=2):
    cmd = ["wget", "-q", "-O", dest or "-", f"--timeout={timeout}", f"--tries={tries}", "-U", ua]
    if ref:
        cmd += ["--referer", ref]
    cmd.append(url)
    p = subprocess.run(cmd, capture_output=True, text=True)
    if dest:
        return p.returncode == 0
    return (200 if p.returncode == 0 and p.stdout else 1), p.stdout

def valid_zip(path):
    if not os.path.isfile(path) or not zipfile.is_zipfile(path):
        return False
    try:
        with zipfile.ZipFile(path) as zf:
            return zf.testzip() is None
    except Exception:
        return False

def direct_link(html):
    s = BeautifulSoup(html, "html.parser")
    for a in s.find_all("a", href=True):
        h = a["href"].replace("&amp;", "&").strip()
        if "download.php" in h and "key=" in h:
            return h
    fm = s.find("form", action=re.compile(r"download\.php"))
    if fm:
        i_id, i_key = fm.find("input", {"name": "id"}), fm.find("input", {"name": "key"})
        if i_id and i_key and i_id.get("value") and i_key.get("value"):
            return f"/wp-content/themes/APKMirror/download.php?id={i_id['value']}&key={i_key['value']}"
    m = re.search(r"(/wp-content/themes/APKMirror/download\.php\?id=[0-9]+&(?:amp;)?key=[a-zA-Z0-9_%-]+)", html)
    return m.group(1).replace("&amp;", "&") if m else None

rel_url, rel_html = None, ""
for cand in (f"{app_url}youtube-{slug}-release/", f"{app_url}youtube-{slug}-android-apk-download/"):
    c, txt = wget_out(cand, ref=app_url)
    if c == 200 and txt:
        rel_url, rel_html = cand, txt
        break

if not rel_html:
    print(f"❌ Không mở được trang phiên bản YouTube {ver}.")
    sys.exit(1)

soup = BeautifulSoup(rel_html, "html.parser")
pri, fb = {"apk": None, "apkm": None}, {"apk": None, "apkm": None}

for row in soup.select("div.table-row"):
    a = row.select_one("a.accent_color")
    if not a or not a.get("href"):
        continue
    href, low = urljoin(base, a["href"].strip()), row.get_text(" ", strip=True).lower()
    ext = "apkm" if "bundle" in low else "apk"
    if any(k in low for k in ("universal", "noarch")):
        pri[ext] = pri[ext] or href
    elif "arm64-v8a" in low:
        fb[ext] = fb[ext] or href

variants = [(ext, "universal/noarch" if pri[ext] else "arm64-v8a", pri[ext] or fb[ext])
            for ext in ("apk", "apkm") if (pri[ext] or fb[ext])]
if not variants:
    print("❌ Không tìm thấy biến thể APK/APKM phù hợp.")
    sys.exit(1)

print(f"✔ Tìm thấy {len(variants)} định dạng: {', '.join(e.upper() for e, _, _ in variants)}")

ok = 0
for i, (ext, arch, v_url) in enumerate(variants):
    c, v_html = wget_out(v_url, ref=rel_url)
    if c != 200 or not v_html:
        print(f"❌ Lỗi trang biến thể {ext.upper()}.")
        continue

    s_var = BeautifulSoup(v_html, "html.parser")
    btn = s_var.select_one("a.downloadButton") or s_var.find("a", href=re.compile(r"/download/\?key="))
    if not btn or not btn.get("href"):
        print(f"❌ Thiếu nút Download ({ext.upper()}).")
        continue

    dl_page = urljoin(base, btn["href"].replace("&amp;", "&").strip())
    c2, dl_html = wget_out(dl_page, ref=v_url)
    d_href = direct_link(dl_html) if c2 == 200 and dl_html else None
    if not d_href:
        print(f"❌ Không lấy được link download.php ({ext.upper()}).")
        continue

    out_p, part_p = os.path.join(out_dir, f"YouTube.{ext}"), os.path.join(out_dir, f"YouTube.{ext}.part")
    print(f"⏳ Đang tải ({arch}): {out_p}...")
    if not wget_out(urljoin(base, d_href), ref=dl_page, dest=part_p, timeout=120) or not valid_zip(part_p):
        os.path.exists(part_p) and os.remove(part_p)
        print(f"❌ Tải hoặc kiểm tra file {ext.upper()} thất bại.")
        continue

    os.replace(part_p, out_p)
    print(f"🎉 Hoàn tất {out_p} ({os.path.getsize(out_p)/(1024*1024):.2f} MB)")
    ok += 1
    if i < len(variants) - 1:
        time.sleep(2)

if ok == 0:
    sys.exit(1)
EOF
}

# Load dữ liệu cài đặt: . $HOME/.github/
#Ton=' -e "feature"'
Tof=' -e "Disable Play Store updates" -e "Hide ads" -e "Video ads" -e "SponsorBlock" -e "Copy video URL" -e "Double tap to seek" -e "Downloads" -e "Loop video" -e "Reload video" -e "Seekbar" -e "Swipe controls" -e "Change header" -e "Navigation bar" -e "Captions" -e "Ambient mode" -e "Miniplayer" -e "Exit fullscreen mode" -e "Open videos fullscreen" -e "Custom player overlay opacity" -e "Return YouTube Dislike" -e "Open Shorts in regular player" -e "Spoof app version" -e "Alternative thumbnails" -e "Bypass image region restrictions" -e "Spoof device dimensions" -e "Bypass URL redirects" -e "Open links externally" -e "Sanitize sharing links" -e "Open system share sheet" -e "Video quality" -e "Playback speed" -e "Change start page" -d "Override YouTube Music actions" -d "Shorts autoplay" -d "Disable layout updates" -d "Change form factor" '
[ "$TYPE" == 'true' ] && Mro='-d "GmsCore support" -d "Change package name" -d "Custom branding"' || Mro='-e "GmsCore support" -e "Change package name" -e "Custom branding"'

# Xoá lib dựa vào abi
if [ "$DEVICE" == "arm64-v8a" ]; then
lib="lib/x86/* lib/x86_64/* lib/armeabi-v7a/*"
libm="*x86* *x86_64* *armeabi_v7a*"
ach="arm64"
elif [ "$DEVICE" == "x86" ]; then
lib="lib/x86_64/* lib/arm64-v8a/* lib/armeabi-v7a/*"
libm="*x86_64* *arm64-v8a* *armeabi-v7a*"
ach="x86"
elif [ "$DEVICE" == "x86_64" ]; then
lib="lib/x86/* lib/arm64-v8a/* lib/armeabi-v7a/*"
libm="*x86* *arm64-v8a* *armeabi-v7a*"
ach="x64"
elif [ "$DEVICE" == "armeabi-v7a" ]; then
lib="lib/arm64-v8a/* lib/x86/* lib/x86_64/*"
libm="*arm64-v8a* *x86* *x86_64*"
ach="arm"
fi

echo
# Tải tool cli
echo "- Tải tool cli, patches..."
if [ "$DEV" == "Develop" ]; then echo "  Dùng Dev"
pbdev morphe-desktop morphe-desktop jar -all
pbdev morphe-patches patches mpp
Ves1=$(Xem https://raw.githubusercontent.com/MorpheApp/morphe-patches/main/patches-list.json | jq -r '.patches[0].compatiblePackages[] | select(.packageName == "com.google.android.youtube") | .targets[] | select(.isExperimental == true) | .version' | head -n 1)
Ves2=$(java -jar $lib1 list-versions --patches $lib2 --prerelease | sed -n '/com.google.android.youtube/,$p' | grep -oEm1 '[0-9]+\.[0-9]+\.[0-9]+')
else echo "  Dùng Stable"
pbsta morphe-desktop morphe-desktop jar -all
pbsta morphe-patches patches mpp
Ves1=$(Xem https://raw.githubusercontent.com/MorpheApp/morphe-patches/main/patches-list.json | jq -r '.patches[0].compatiblePackages[] | select(.packageName == "com.google.android.youtube") | .targets[] | select(.isExperimental == false) | .version' | head -n 1)
Ves2=$(java -jar $lib1 list-versions --patches $lib2 | sed -n '/com.google.android.youtube/,$p' | grep -oEm1 '[0-9]+\.[0-9]+\.[0-9]+')
fi

Ves=$Ves2
echo " Phiên bản: $Ves"

if [ "$VERSION" == 'New' ]; then
VER=$(Xem "https://www.apkmirror.com/apk/google-inc/youtube/feed/" | grep -m1 -oP '(?<=YouTube )[\d.]+')
[ -z "$VER" ] && VER=$Ves
Kad=Build
V=V
elif [ "$VERSION" == 'Auto' ]; then
VER=$Ves
[ -z "$Ves" ] && VER=$(Xem "https://www.apkmirror.com/apk/google-inc/youtube/feed/" | grep -m1 -oP '(?<=YouTube )[\d.]+')
Kad=Auto
V=U
else
Ves="$VERSION"
VER="$VERSION"
Kad=Edit
V=N
fi

Upenv V "$V"
Upenv Kad "$Kad"
Upenv VER "$VER"

if [[ "$VERSION" == 'Auto' ]] && [[ "$(Xem https://github.com/$GITHUB_REPOSITORY/releases/download/Up/Up-M${V}notes.json | grep -cm1 "${VER//./}")" == 1 ]]; then
echo "! Là phiên bản mới nhất."
#gh run cancel $GITHUB_RUN_ID
#sleep 10
#exit 0
fi

if [ "$Ves" != "$VER" ]; then echo "- Không hỗ trợ phiên bản $VER" && exit 0; fi

echo "- Tải YouTube $VER apk, apks..."
# Tải YouTube apk
printf '{
  "options": {
    "outDir": "apk"
  },
  "apps": [
    {
      "org": "google-inc",
      "repo": "youtube",
      "version": "$VER",
      "type": "apk",
      "outFile": "YouTube"
    }
  ]
}' > apps.json
#tapkm
#$HOME/.github/apkmd apps.json

LUU="$PWD/apk" && taiyt

ls apk/*.apk*

if [ "$TYPE" == 'true' ]; then
 if [ -f apk/YouTube.apk ]; then 
 echo "- Giải nén Lib"
 unzip -qo apk/YouTube.apk lib/$DEVICE/* -d tmp || echo " •Không có lib!"
 fi
 if [ -f apk/YouTube.apkm ]; then 
 echo "- Giải nén base.apk"
 for f in 'base.apk' "split_config.${DEVICE//-/_}.apk" 'split_config.xxhdpi.apk' 'split_config.vi.apk'; do unzip -qo apk/YouTube.apkm "$f" -d Tav || echo " •Không có tập tin $f"; done
 fi
fi

if [ -f apk/YouTube.apk ]; then 
echo "- Xoá lib thừa apk"
rm -f apk/YouTube.apkm 2>/dev/null
tapk='apk/YouTube.apk'
apkeditor d -t sig -i "$tapk" -sig "signatures_dir" &>/dev/null 
zip -qr $tapk -d $lib || echo " •Không có lib cần xoá!"
fi
if [ -f apk/YouTube.apkm ]; then
echo "- Xoá lib thừa apkm"
[ -f Tav/base.apk ] && apkeditor d -t sig -i "Tav/base.apk" -sig "signatures_dir" &>/dev/null
tapk='apk/YouTube.apkm'
zip -qr $tapk -d $libm || echo " •Không có lib cần xoá!"
fi

# MOD YouTube 
echo "▼ Bắt đầu quá trình xây dựng..."
echo
tam=$PWD/lib/tam && mkdir -p $tam
tenapk=$(find "$PWD/apk" -maxdepth 1 -name "*.apk" | head -n 1)
[ -z "$tenapk" ] && tenapk=$(find "$PWD/apk" -maxdepth 1 -name "*.apkm" | head -n 1)
eval "java -Djava.io.tmpdir=$HOME -jar $lib1 patch -p $lib2 -t $tam --disable-purge --keystore "$KN" --keystore-password "$KP" --keystore-entry-alias "$KA" --keystore-entry-password "$KP" -o YT.apk $tapk "$Tof $Ton $Mro $feature""
echo '- Quá trình xây dựng apk xong.'
echo

# Chờ xây dựng xong
if [ "$TYPE" == 'true' ]; then
echo "Tạo rsign..."
cp -rf YT.apk $HOME/Tav/YouTube.apk
cp -rf YT.apk "$HOME/Up/MYT-$VER-$ach-rsign.apk" 2>/dev/null
[ "$(ls -A tmp 2>/dev/null)" ] && cd tmp && zip -qr $HOME/YT.apk *
cd $HOME
apkeditor b -f -t sig -i YT.apk -sig "$PWD/signatures_dir" -o "$HOME/Up/MYT-$VER-$ach-rsigns.apk" &>/dev/null
else
#apksigns YT.apk $HOME/Up/MYT-$VER-$ach.apk
cp -rf YT.apk $HOME/Up/MYT-$VER-$ach.apk
ls Up
exit 0
fi

# Tạo thư viện
cp -rf $HOME/.github/Tools/sqlite3_$ach Tav/sqlite3
cd Tav && tar -cf - * | xz -9kz > $HOME/.github/Modun/lib.tar.xz
cd $HOME

# Tạo module.prop
echo 'id=YouTube
name=YouTube Morphe '$Kad'
author=chamchamfy
description=Build '$date', YouTube edited tool by Morphe mod added disable play store updates.
version='$VER'
versionCode='${VER//./}'
updateJson=https://github.com/'$GITHUB_REPOSITORY'/releases/download/Up/Up-M'$V$ach'.json
' > $HOME/.github/Modun/module.prop

# Tạo json
echo '{
"version": "'$VER'",
"versionCode": "'${VER//./}'",
"zipUrl": "https://github.com/'$GITHUB_REPOSITORY'/releases/download/M'$V$VER'/MYT-Hybrid-'$VER'-'$ach'.Zip",
"changelog": "https://github.com/'$GITHUB_REPOSITORY'/releases/download/Up/Up-M'$V'notes.json"
}' > "Up-M$V$ach.json"

echo -e 'Update '$date' \nYouTube: '$VER' \nVersion: '${VER//./}'\nAuto by chamchamfy' > Up-M${V}notes.json

# Tạo module
cd $HOME/.github/Modun
zip -qr $HOME/Up/MYT-Hybrid-$VER-$ach.zip *
cd $HOME
ls Up
