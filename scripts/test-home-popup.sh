#!/bin/bash
set -e

# ============================================================
# Home Popup - Test Runner
#
# Levanta un PostgreSQL efímero en puerto 5433 para que los
# tests no toquen la BD local. Al finalizar, baja el contenedor.
#
# Uso:
#   ./scripts/test-home-popup.sh            # run all
#   ./scripts/test-home-popup.sh --unit     # solo unit tests
#   ./scripts/test-home-popup.sh --e2e      # solo E2E backend
#   ./scripts/test-home-popup.sh --playwright # solo Playwright
#   ./scripts/test-home-popup.sh --keep-db  # no bajar BD al final
# ============================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SERVICE_DIR="$ROOT_DIR/retail-media-service"
UI_DIR="$ROOT_DIR/retail-media-ui"
COMPOSE_FILE="$SCRIPT_DIR/docker-compose.test.yml"

TEST_DB_URL="postgresql://postgres:postgres@localhost:5433/retail_media_test?schema=public"

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# --- Parse flags ---
RUN_UNIT=true
RUN_E2E=true
RUN_PLAYWRIGHT=true
KEEP_DB=false

for arg in "$@"; do
  case $arg in
    --unit)       RUN_UNIT=true;  RUN_E2E=false;  RUN_PLAYWRIGHT=false ;;
    --e2e)        RUN_UNIT=false; RUN_E2E=true;   RUN_PLAYWRIGHT=false ;;
    --playwright) RUN_UNIT=false; RUN_E2E=false;  RUN_PLAYWRIGHT=true  ;;
    --keep-db)    KEEP_DB=true ;;
  esac
done

echo -e "${CYAN}=== Home Popup Test Suite ===${NC}"
echo ""

# ---- Postgres de test (efímero) ----
DOCKER_COMPOSE_CMD=""
detect_docker_compose() {
  if docker compose version > /dev/null 2>&1; then
    DOCKER_COMPOSE_CMD="docker compose"
  elif docker-compose version > /dev/null 2>&1; then
    DOCKER_COMPOSE_CMD="docker-compose"
  else
    echo -e "${RED}[DB] Error: docker compose no encontrado.${NC}"
    exit 1
  fi
}

start_test_db() {
  detect_docker_compose
  echo -e "${YELLOW}[DB] Levantando PostgreSQL de test (puerto 5433)...${NC}"

  # Bajar primero por si quedó en mal estado
  $DOCKER_COMPOSE_CMD -f "$COMPOSE_FILE" down > /dev/null 2>&1 || true

  $DOCKER_COMPOSE_CMD -f "$COMPOSE_FILE" up -d
  if [ $? -ne 0 ]; then
    echo -e "${RED}[DB] Error al levantar el contenedor.${NC}"
    exit 1
  fi

  # Esperar hasta que postgres esté listo
  echo -n "  Esperando postgres"
  local retries=30
  while [ $retries -gt 0 ]; do
    if docker exec retail-media-postgres-test pg_isready -U postgres -q 2>/dev/null; then
      echo ""
      echo -e "${GREEN}[DB] PostgreSQL listo.${NC}"
      return 0
    fi
    echo -n "."
    retries=$((retries - 1))
    sleep 1
  done
  echo ""
  echo -e "${RED}[DB] Timeout esperando PostgreSQL.${NC}"
  exit 1
}

stop_test_db() {
  if [ "$KEEP_DB" = false ] && [ -n "$DOCKER_COMPOSE_CMD" ]; then
    echo -e "${YELLOW}[DB] Bajando PostgreSQL de test...${NC}"
    $DOCKER_COMPOSE_CMD -f "$COMPOSE_FILE" down > /dev/null 2>&1 || true
    echo -e "${GREEN}[DB] BD de test eliminada (datos borrados).${NC}"
  elif [ "$KEEP_DB" = true ]; then
    echo -e "${CYAN}[DB] --keep-db activo: contenedor sigue en puerto 5433.${NC}"
  fi
}

trap stop_test_db EXIT

# ---- Cargar nvm si está disponible ----
load_nvm() {
  if [ -s "$HOME/.nvm/nvm.sh" ]; then
    # shellcheck source=/dev/null
    source "$HOME/.nvm/nvm.sh"
    nvm use 2>/dev/null || true
  elif command -v nvm &>/dev/null; then
    nvm use 2>/dev/null || true
  else
    echo -e "${CYAN}  (nvm no encontrado, usando Node $(node -v))${NC}"
  fi
}

# ---- Step 1: Unit Tests (no necesitan BD) ----
if [ "$RUN_UNIT" = true ]; then
  echo -e "${YELLOW}[1/3] Unit tests (vas-popup)...${NC}"
  cd "$SERVICE_DIR"
  load_nvm

  npm test -- --testPathPatterns=vas-popup --coverage
  echo -e "${GREEN}[1/3] Unit tests PASSED${NC}"
  echo ""
fi

# ---- Step 2: Backend E2E Tests ----
if [ "$RUN_E2E" = true ]; then
  start_test_db

  echo -e "${YELLOW}[2/3] Backend E2E tests...${NC}"
  cd "$SERVICE_DIR"
  load_nvm

  # Apuntar Prisma a la BD de test
  export DATABASE_URL="$TEST_DB_URL"

  # Migraciones + seed en BD de test
  echo -e "${CYAN}  Ejecutando migraciones...${NC}"
  npx prisma migrate deploy 2>/dev/null || npx prisma db push --force-reset 2>/dev/null || true

  echo -e "${CYAN}  Ejecutando seeds...${NC}"
  npx prisma db seed 2>/dev/null || true

  npm run test:e2e -- --testPathPatterns=home-popup
  echo -e "${GREEN}[2/3] Backend E2E tests PASSED${NC}"
  echo ""
fi

# ---- Step 3: Frontend E2E Tests (Playwright) ----
if [ "$RUN_PLAYWRIGHT" = true ]; then
  echo -e "${YELLOW}[3/3] Frontend E2E tests (Playwright)...${NC}"
  cd "$UI_DIR"

  if command -v nvm &> /dev/null; then
    nvm use 2>/dev/null || true
  fi

  load_nvm
  npx playwright install chromium --with-deps 2>/dev/null || true
  npx playwright test e2e/home-popup.spec.ts
  echo -e "${GREEN}[3/3] Frontend E2E tests PASSED${NC}"
  echo ""
fi

echo -e "${GREEN}=== Todos los tests PASSED ===${NC}"
