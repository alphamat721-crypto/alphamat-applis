#!/bin/bash
# Publie une version dans CE dépôt (jeton GITHUB_TOKEN du workflow) :
#   Release « <prefixe>-vX.Y.Z » (noms versionnés, que les applis consultent pour les mises à jour)
#   Release fixe « <prefixe> » (noms constants = liens qui donnent toujours la dernière version)
# usage : publier.sh prefixe Nom version apk_complet [apk_lite]
set -euo pipefail
p="$1"; n="$2"; v="$3"; c="$4"; l="${5:-}"
t=$(mktemp -d)
mkdir -p "$t/fixe"
cp "$c" "$t/${n}_v$v.apk"; cp "$c" "$t/fixe/${n}.apk"
if [ -n "$l" ]; then
  cp "$l" "$t/${n}_Lite_v$v.apk"; cp "$l" "$t/fixe/${n}_Lite.apk"
  corps="${n}_v$v.apk : Android 8 et plus
${n}_Lite_v$v.apk : Android 5.1 et plus (version Lite)"
else
  corps="${n}_v$v.apk"
fi
# SavoirPlus (ex-FasoConcours) : l'ancien nom reste servi avec le MÊME APK, pour les applis déjà installées
if [ "$p" = "fasoconcours" ]; then cp "$c" "$t/fixe/FasoConcours.apk"; fi
if gh release view "$p-v$v" >/dev/null 2>&1; then
  echo "$p-v$v existe déjà : fichiers remplacés"
  gh release upload "$p-v$v" "$t/${n}_v$v.apk" ${l:+"$t/${n}_Lite_v$v.apk"} --clobber
else
  gh release create "$p-v$v" "$t/${n}_v$v.apk" ${l:+"$t/${n}_Lite_v$v.apk"} --title "$n $v" --notes "$corps" --latest=false
fi
# Lien fixe : mêmes APK sous des noms constants
# Nouveautés affichées par l'appli : outils/nouveautes/<prefixe>.txt (1re ligne = version, puis des lignes « • … »)
notes="Dernière version : $v."
f="outils/nouveautes/$p.txt"
if [ -f "$f" ] && [ "$(head -n 1 "$f" | tr -d '\r')" = "$v" ]; then
  notes="$notes
$(tail -n +2 "$f" | tr -d '\r')"
fi
if gh release view "$p" >/dev/null 2>&1; then
  gh release edit "$p" --title "$n (toujours la dernière version)" --notes "$notes" --latest=false >/dev/null
  gh release upload "$p" "$t"/fixe/*.apk --clobber
else
  gh release create "$p" "$t"/fixe/*.apk --title "$n (toujours la dernière version)" --notes "$notes" --latest=false
fi
rm -rf "$t"
echo "Publié : $n $v"
