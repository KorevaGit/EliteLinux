#!/usr/bin/env bash
# Кладёт в config/packages.chroot сторонние .deb, которых нет в репозиториях:
# Zoom и LocalSend (с сайтов), EliteSIP, EliteRec и EliteMic (выпуски из соседних проектов).
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PKG="${ROOT}/config/packages.chroot"
# проекты EliteSIP, EliteRec и EliteMic; образ собирается и из копии на другом диске
PROJECTS="${ELITE_PROJECTS:-/media/koreva/EliteDev1/projects}"
mkdir -p "$PKG"

# самый свежий выпуск из каталога проекта (ELITESIP_DEB=… и т.п. — взять конкретный файл)
latest() {
  local f
  f="$(ls -1 "$1"/$2 2>/dev/null | sort -V | tail -1)"
  [[ -n "$f" ]] || { echo "нет выпуска $1/$2" >&2; exit 1; }
  echo "$f"
}

if [[ ! -f "$PKG/zoom_amd64.deb" ]]; then
  curl -fL --retry 5 --retry-all-errors --retry-delay 5 -o "$PKG/zoom_amd64.deb" https://zoom.us/client/latest/zoom_amd64.deb
fi

# LocalSend — передача файлов между ПК по локальной сети (официальный .deb с GitHub)
LOCALSEND_VER=1.19.0
if [[ ! -f "$PKG/localsend_amd64.deb" ]]; then
  curl -fL --retry 5 --retry-all-errors --retry-delay 5 -o "$PKG/localsend_amd64.deb" \
    "https://github.com/localsend/localsend/releases/download/v${LOCALSEND_VER}/LocalSend-${LOCALSEND_VER}-linux-x86-64.deb"
fi

# EliteSIP, EliteRec, EliteMic — пакеты как есть. Ранние выпуски EliteSIP требовали
# libicu74, которой нет в Debian 13; с тех пор в control «libicu74 | libicu76».
ELITESIP_DEB="${ELITESIP_DEB:-$(latest "$PROJECTS/Linux EliteSip/artifacts/linux" 'EliteSIP-*.deb')}"
ELITEREC_DEB="${ELITEREC_DEB:-$(latest "$PROJECTS/EliteRec Linux/artifacts/release" '*/EliteRec-*.deb')}"
ELITEMIC_DEB="${ELITEMIC_DEB:-$(latest "$PROJECTS/EliteMic/dist/release" '*/EliteMic-*.deb')}"
for pair in "elitesip:$ELITESIP_DEB" "eliterec:$ELITEREC_DEB" "elitemic:$ELITEMIC_DEB"; do
  name="${pair%%:*}" deb="${pair#*:}"
  [[ "$(dpkg-deb -f "$deb" Package)" == "$name" ]] || { echo "$deb — не пакет $name" >&2; exit 1; }
  if [[ "$name" == elitesip ]] && ! dpkg-deb -f "$deb" Depends | grep -q 'libicu76'; then
    echo "$deb: зависимость libicu74 без libicu76 — в Debian 13 не встанет, нужен выпуск с исправленным control" >&2
    exit 1
  fi
  echo "$name: $(dpkg-deb -f "$deb" Version) ($(basename "$deb"))"
  cp "$deb" "$PKG/${name}_amd64.deb"
done

# пакеты с патчами EliteLinux (patches/) — собираются один раз, долго.
# После правки патча удалить старый .deb из config/packages.chroot.
build_patched() {
  ls "$PKG/$1"_*+elite*_amd64.deb >/dev/null 2>&1 || "${ROOT}/scripts/build-patched.sh" "$1" "$2"
}
build_patched lightdm-gtk-greeter "без «Other...» при выключенном ручном вводе логина"
build_patched xfce4-whiskermenu-plugin "подписи на кнопках «Заблокировать», «Выйти», «Выключить»"

ls -la "$PKG"
