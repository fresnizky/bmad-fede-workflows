#!/bin/bash
#
# BMAD Fede Workflows - Updater
#
# Actualiza los workflows a la última versión.
#
# Uso:
#   ./update.sh [project_path]
#
# O desde el proyecto:
#   curl -fsSL https://raw.githubusercontent.com/fresnizky/bmad-fede-workflows/main/update.sh | bash
#

set -e

# Configuración
MODULE_NAME="fede"
REPO_URL="https://github.com/fresnizky/bmad-fede-workflows"

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
log_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_step() { echo -e "${BLUE}[STEP]${NC} $1"; }

echo ""
echo "=============================================="
echo "  BMAD Fede Workflows Updater"
echo "=============================================="
echo ""

# Determinar directorio del proyecto
PROJECT_ROOT="${1:-$(pwd)}"
cd "$PROJECT_ROOT"

# Verificar instalación existente
if [ ! -d "_bmad/${MODULE_NAME}" ]; then
    log_error "El módulo '${MODULE_NAME}' no está instalado."
    log_info "Ejecuta install.sh primero."
    exit 1
fi

# Obtener versión actual
CURRENT_VERSION="unknown"
if [ -f "_bmad/${MODULE_NAME}/version.txt" ]; then
    CURRENT_VERSION=$(cat "_bmad/${MODULE_NAME}/version.txt")
fi
log_info "Versión actual: ${CURRENT_VERSION}"

# Obtener última versión
log_step "Verificando última versión..."
TEMP_DIR=$(mktemp -d)
git clone --depth 1 "${REPO_URL}.git" "$TEMP_DIR" 2>/dev/null || {
    log_error "Error accediendo al repositorio."
    exit 1
}

NEW_VERSION="unknown"
if [ -f "$TEMP_DIR/module/config.yaml" ]; then
    NEW_VERSION=$(grep "^version:" "$TEMP_DIR/module/config.yaml" | cut -d'"' -f2)
fi
log_info "Última versión: ${NEW_VERSION}"

if [ "$CURRENT_VERSION" == "$NEW_VERSION" ]; then
    log_info "Ya tienes la última versión."
    rm -rf "$TEMP_DIR"
    exit 0
fi

# Confirmar actualización
echo ""
log_warn "Se actualizará de v${CURRENT_VERSION} a v${NEW_VERSION}"
read -p "¿Continuar? [s/N]: " confirm
if [[ ! "$confirm" =~ ^[sS]$ ]]; then
    log_info "Actualización cancelada."
    rm -rf "$TEMP_DIR"
    exit 0
fi

# Backup
log_step "Creando backup..."
BACKUP_DIR="_bmad/${MODULE_NAME}.backup.$(date +%Y%m%d%H%M%S)"
cp -r "_bmad/${MODULE_NAME}" "$BACKUP_DIR"
log_info "Backup en: ${BACKUP_DIR}"

# Actualizar workflows
log_step "Actualizando workflows..."
rm -rf "_bmad/${MODULE_NAME}/workflows"
mkdir -p "_bmad/${MODULE_NAME}/workflows"

if [ -d "${TEMP_DIR}/module/workflows/orchestrate" ]; then
    cp -r "${TEMP_DIR}/module/workflows/orchestrate" "_bmad/${MODULE_NAME}/workflows/"
    log_info "  ✓ orchestrate"
fi

if [ -d "${TEMP_DIR}/module/workflows/exploratory-qa" ]; then
    mkdir -p "_bmad/${MODULE_NAME}/workflows/testarch"
    cp -r "${TEMP_DIR}/module/workflows/exploratory-qa" "_bmad/${MODULE_NAME}/workflows/testarch/"
    log_info "  ✓ testarch-exploratory-qa"
fi

# Actualizar config
if [ -f "${TEMP_DIR}/module/config.yaml" ]; then
    cp "${TEMP_DIR}/module/config.yaml" "_bmad/${MODULE_NAME}/"
fi

# Actualizar templates
log_step "Actualizando templates..."
if [ -d "${TEMP_DIR}/templates/worktree-claude-md" ]; then
    cp -r "${TEMP_DIR}/templates/worktree-claude-md/"* "templates/worktree-claude-md/" 2>/dev/null || true
    log_info "  ✓ worktree-claude-md templates"
fi

# Actualizar scripts
log_step "Actualizando scripts..."
if [ -f "${TEMP_DIR}/scripts/setup-worktrees.sh" ]; then
    cp "${TEMP_DIR}/scripts/setup-worktrees.sh" "scripts/"
    chmod +x "scripts/setup-worktrees.sh"
    log_info "  ✓ setup-worktrees.sh"
fi

# Guardar nueva versión
echo "$NEW_VERSION" > "_bmad/${MODULE_NAME}/version.txt"

# Limpiar
rm -rf "$TEMP_DIR"

echo ""
echo "=============================================="
echo "  Actualización Completada"
echo "=============================================="
echo ""
echo "Actualizado de v${CURRENT_VERSION} a v${NEW_VERSION}"
echo ""
echo "Backup guardado en: ${BACKUP_DIR}"
echo ""
echo "Reinicia Claude Code para aplicar los cambios."
echo ""
