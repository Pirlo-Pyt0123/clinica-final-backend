#!/usr/bin/env bash
# Levanta Oracle 21c, la API y la web en GitHub Codespaces con un solo enlace (puerto 3000).
# Uso: bash codespace.sh        (Ctrl+C detiene la web y la API; Oracle sigue encendido)
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WEB_REPO="${WEB_REPO:-https://github.com/Pirlo-Pyt0123/clinica-final-web.git}"
WEB_BRANCH="${WEB_BRANCH:-main}"
WEB_DIR="${WEB_DIR:-$HOME/clinica-final-web}"
DB="${DB:-oracle-xe21c}"
DB_PORT="${DB_PORT:-1521}"
API_PORT="${API_PORT:-3001}"
WEB_PORT="${WEB_PORT:-3000}"
export TZ=America/La_Paz   # Oracle y la API deben usar la misma zona horaria

step() { printf '\n==> %s\n' "$*"; }
die()  { printf '\nERROR: %s\n' "$*" >&2; exit 1; }

# Claves aleatorias, creadas una sola vez y fuera de git (.env está en .gitignore)
if [ ! -f "$ROOT/.env" ]; then
  (umask 077; printf 'JWT_SECRET=%s\nSYS_PASSWORD=Sys%s\n' "$(openssl rand -hex 32)" "$(openssl rand -hex 10)" > "$ROOT/.env")
fi
set -a; . "$ROOT/.env"; set +a
: "${JWT_SECRET:?falta en .env}" "${SYS_PASSWORD:?falta en .env}"

command -v pnpm >/dev/null || npm install -g pnpm@10

step "Oracle 21c (la primera vez descarga la imagen y tarda unos minutos)"
if docker container inspect "$DB" >/dev/null 2>&1; then
  docker start "$DB" >/dev/null
else
  docker run -d --name "$DB" -p "127.0.0.1:$DB_PORT:1521" -e TZ="$TZ" -e ORACLE_PASSWORD="$SYS_PASSWORD" \
    -v "${DB}_data:/opt/oracle/oradata" gvenzl/oracle-xe:21.3.0 >/dev/null
fi
for i in $(seq 1 120); do
  docker exec "$DB" healthcheck.sh >/dev/null 2>&1 && break
  [ "$i" = 120 ] && die "Oracle no respondió. Revisa: docker logs $DB"
  sleep 3
done

APP_LOGIN='clinicafinalbd/ClinicaFinal2026@//localhost:1521/XEPDB1'
app_sql() { docker exec -i -e NLS_LANG=.AL32UTF8 "$DB" sqlplus -S -L "$APP_LOGIN"; }
teeth() { printf 'set heading off feedback off pages 0\nselect count(*) from teeth;\n' | app_sql 2>/dev/null | tr -d '[:space:]' || true; }

if [ "$(teeth)" != 52 ]; then
  step "Cargando tablas, paquetes y datos de prueba"
  docker exec "$DB" mkdir -p /tmp/sql
  for f in "$ROOT"/sql/*.sql; do docker cp -q "$f" "$DB:/tmp/sql/"; done
  printf 'whenever sqlerror exit failure\n@/tmp/sql/00_create_schema_user.sql\n' |
    docker exec -i "$DB" sqlplus -S -L "system/$SYS_PASSWORD@//localhost:1521/XEPDB1" >/dev/null ||
    die "No se pudo crear el usuario. Si una carga anterior quedó a medias, empieza de cero: docker rm -f $DB && docker volume rm ${DB}_data"
  {
    echo 'whenever sqlerror exit failure'
    for f in "$ROOT"/sql/*.sql; do
      case "$f" in */00_*) ;; *) echo "@/tmp/sql/$(basename "$f")" ;; esac
    done
  } | app_sql > "$ROOT/.sql-load.log" || die "Falló la carga. Detalle en .sql-load.log"
  [ "$(teeth)" = 52 ] || die "La carga no terminó bien. Detalle en .sql-load.log"
fi

# En cada arranque aplica los SQL nuevos o modificados sin borrar datos. Se omiten
# 00 (usuario), 01 (tablas) y 09 (datos de prueba), que solo sirven con la base vacía.
# Todo script nuevo en sql/ debe poder ejecutarse más de una vez.
step "Actualizando paquetes y datos base"
docker exec "$DB" bash -c 'rm -rf /tmp/sql && mkdir -p /tmp/sql'
for f in "$ROOT"/sql/*.sql; do docker cp -q "$f" "$DB:/tmp/sql/"; done
{
  echo 'whenever sqlerror exit failure'
  for f in "$ROOT"/sql/*.sql; do
    case "$f" in */00_*|*/01_*|*/09_*) ;; *) echo "@/tmp/sql/$(basename "$f")" ;; esac
  done
  echo 'exec dbms_utility.compile_schema(user, false)'
} | app_sql > "$ROOT/.sql-load.log" || die "Falló la actualización. Detalle en .sql-load.log"
INVALID="$(printf "set heading off feedback off pages 0\nselect object_type||' '||object_name from user_objects where status <> 'VALID';\n" | app_sql)"
[ -z "$(printf '%s' "$INVALID" | tr -d '[:space:]')" ] || die "Objetos de Oracle con errores: $INVALID"

step "Compilando la API"
cd "$ROOT"
pnpm install --frozen-lockfile
pnpm run build

step "Compilando la web"
[ -d "$WEB_DIR" ] || git clone --branch "$WEB_BRANCH" "$WEB_REPO" "$WEB_DIR"
cd "$WEB_DIR"
# En cada arranque pasa a la rama elegida y trae lo último de GitHub.
git fetch origin "$WEB_BRANCH"
git checkout "$WEB_BRANCH"
git merge --ff-only FETCH_HEAD
pnpm install --frozen-lockfile
# La web llama a /api en su propio dominio y Next lo reenvía a la API.
NEXT_PUBLIC_API_URL=/api API_PROXY_URL="http://127.0.0.1:$API_PORT" pnpm run build

step "Iniciando"
cd "$ROOT"
ORACLE_CONNECT_STRING="localhost:$DB_PORT/XEPDB1" PORT="$API_PORT" node dist/main.js &
API_PID=$!
trap 'kill "$API_PID" 2>/dev/null || true' EXIT
for i in $(seq 1 30); do
  [ "$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:$API_PORT/api/patients" || true)" = 401 ] && break
  kill -0 "$API_PID" 2>/dev/null || die "La API se cerró al iniciar."
  [ "$i" = 30 ] && die "La API no respondió."
  sleep 1
done

if [ -n "${CODESPACE_NAME:-}" ]; then
  step "Enlace: https://$CODESPACE_NAME-$WEB_PORT.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"
  echo "Para compartirlo: pestaña PORTS > clic derecho en $WEB_PORT > Port Visibility > Public"
else
  step "Enlace: http://localhost:$WEB_PORT"
fi
cd "$WEB_DIR"
node_modules/.bin/next start -p "$WEB_PORT"
