#!/usr/bin/env bash
# Prepara o ambiente de correcao numa maquina nova, ou confere um que ja existe.
# Pode rodar quantas vezes quiser: o que ja esta pronto fica como esta.
#
# Uso, da raiz do ambiente:   ./setup.sh
# Saida: 0 tudo pronto | 1 ha pendencias (listadas no fim, marcadas com [!])
set -u
RAIZ=$(cd "$(dirname "$0")" && pwd)
SKILLS_REPO=${SKILLS_REPO:-https://github.com/devfullcycle/skills-challenge-corrections}
PEND=0
passo() { printf '\n== %s\n' "$*"; }
ok()    { printf '  [ok] %s\n' "$*"; }
falta() { printf '  [!]  %s\n' "$*"; PEND=$((PEND+1)); }
cd "$RAIZ" || exit 1

passo "1. Programas necessarios"
for c in git docker node npm uv python3 jq gh java curl; do
  if command -v "$c" >/dev/null 2>&1; then ok "$c"; else falta "$c nao encontrado (pre-requisitos no README)"; fi
done
docker info >/dev/null 2>&1 && ok "docker responde sem sudo" || falta "docker nao responde: servico parado ou usuario fora do grupo docker"
gh auth status >/dev/null 2>&1 && ok "gh autenticado" || falta "gh sem login: rode 'gh auth login' (usado para ler PRs e forks dos alunos)"

passo "2. Skills de correcao em .claude/skills"
# O Claude Code so reconhece as skills nessa pasta exata: o clone vai direto para .claude/skills.
if [ -d .claude/skills/.git ]; then
  if git -C .claude/skills pull -q --ff-only 2>/dev/null; then ok "ja clonadas; atualizadas com a main ($(git -C .claude/skills log -1 --format=%h))"
  else ok "ja clonadas (nao atualizei: ha alteracoes locais ou a main divergiu; resolva com git dentro de .claude/skills)"; fi
elif [ -e .claude/skills ]; then
  falta ".claude/skills existe mas nao e o clone do repositorio das skills: mova ou apague e rode de novo"
else
  git clone -q "$SKILLS_REPO" .claude/skills && ok "clonadas de $SKILLS_REPO" || falta "nao consegui clonar $SKILLS_REPO (precisa de acesso ao repositorio da organizacao)"
fi

passo "3. FC_HOME em .claude/settings.local.json"
python3 -I - "$RAIZ" <<'EOF'
import json, os, sys
raiz = sys.argv[1]; p = os.path.join(raiz, '.claude/settings.local.json')
d = json.load(open(p)) if os.path.exists(p) else {}
antes = d.get('env', {}).get('FC_HOME')
d.setdefault('env', {})['FC_HOME'] = raiz
with open(p, 'w') as f: json.dump(d, f, indent=2, ensure_ascii=False); f.write('\n')
print(f"  [ok] FC_HOME={raiz}" + ("" if antes in (None, raiz) else f" (antes: {antes})"))
EOF

passo "4. Pastas de trabalho"
mkdir -p entregas lotes logs .cache/images && ok "entregas/ lotes/ logs/ .cache/"

passo "5. Caches compartilhados (.cache/)"
if [ -f .cache/fc-playwright/node_modules/playwright/package.json ]; then ok "Playwright $(node -p "require('./.cache/fc-playwright/node_modules/playwright/package.json').version")"
else
  mkdir -p .cache/fc-playwright
  ( cd .cache/fc-playwright && { [ -f package.json ] || npm init -y >/dev/null; } && npm i -s playwright@1.65.2 && npx playwright install chromium ) \
    && ok "Playwright 1.65.2 + Chromium instalados" || falta "falhou instalar o Playwright em .cache/fc-playwright"
fi
base() { # $1 pasta, $2 repositorio, $3 commit
  if [ -d ".cache/$1/.git" ]; then ok "$1 ($(git -C ".cache/$1" log -1 --format=%h))"; return 0; fi
  git clone -q "$2" ".cache/$1" && git -C ".cache/$1" checkout -q "$3" && ok "$1 clonado no commit $3" || { falta "nao consegui preparar .cache/$1"; return 1; }
}
base balcao-base https://github.com/devfullcycle/mba-ia-desafio-harness-legado e515681 \
  && { [ -d .cache/balcao-base/blackbox/node_modules ] || ( cd .cache/balcao-base/blackbox && npm ci -s ) && ok "suite caixa-preta do Balcao instalada" || falta "falhou o npm ci em .cache/balcao-base/blackbox"; }
base streamtube-base https://github.com/devfullcycle/mba-ia-greenfield-project 8459b2f

passo "6. Segredos locais (nunca versionados)"
E=.claude/skills/corrige-esteira-acessos-nimbus
if [ -d "$E" ]; then
  [ -f "$E/.env" ] || { cp "$E/.env.exemplo" "$E/.env"; echo "  criado $E/.env a partir do .env.exemplo"; }
  grep -qE '^GOOGLE_API_KEY=.+' "$E/.env" && ok "chave do Gemini da esteira preenchida" || falta "preencha GOOGLE_API_KEY em $E/.env (chave do Google AI Studio usada pela correcao da esteira)"
fi
if [ ! -f CLAUDE.local.md ]; then
  printf '# Local (nao versionar: arquivo no .gitignore)\n\n- Senha do sudo, usada pelo `cleanDocker.sh` (rodar com `echo <senha> | sudo -S bash ./cleanDocker.sh`): <senha>\n' > CLAUDE.local.md
  echo "  criado CLAUDE.local.md"
fi
grep -qE ':[[:space:]]*<senha>[[:space:]]*$' CLAUDE.local.md && falta "troque <senha> pela senha do sudo em CLAUDE.local.md (o orquestrador usa no fim do lote)" || ok "CLAUDE.local.md com a senha do sudo"

passo "7. Imagem substituta do MinIO (StreamTube)"
# minio/minio e quay.io/minio/minio recusam pull; a correcao usa bitnamilegacy/minio quando a imagem do aluno nao baixa.
if docker image inspect bitnamilegacy/minio:latest >/dev/null 2>&1; then ok "bitnamilegacy/minio presente"
elif docker pull -q bitnamilegacy/minio:latest >/dev/null 2>&1; then ok "bitnamilegacy/minio baixada"
else falta "nao consegui baixar bitnamilegacy/minio (a correcao do StreamTube tenta de novo na hora; se falhar, ponha o .tar em .cache/images/)"; fi

echo
if [ "$PEND" -eq 0 ]; then
  echo "Ambiente pronto. Abra o Claude Code nesta pasta e comece um lote:"
  echo "  cd $RAIZ && claude     (depois: /corrigir-lote + as entregas coladas)"
  exit 0
fi
echo "$PEND pendencia(s) marcada(s) com [!] acima. Resolva e rode ./setup.sh de novo."
exit 1
