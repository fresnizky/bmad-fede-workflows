#!/bin/bash
#
# BMAD Fede Workflows - Installer
#
# Instala workflows personalizados para orquestación multi-sesión y QA exploratorio.
#
# Uso:
#   curl -fsSL https://raw.githubusercontent.com/fresnizky/bmad-fede-workflows/main/install.sh | bash
#
# O localmente:
#   ./install.sh [project_path]
#

set -e

# Configuración
MODULE_NAME="fede"
MODULE_VERSION="1.0.0"
REPO_URL="https://github.com/fresnizky/bmad-fede-workflows"
REPO_RAW_URL="https://raw.githubusercontent.com/fresnizky/bmad-fede-workflows/main"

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
echo "  BMAD Fede Workflows Installer v${MODULE_VERSION}"
echo "=============================================="
echo ""

# Determinar directorio del proyecto
PROJECT_ROOT="${1:-$(pwd)}"
cd "$PROJECT_ROOT"

log_info "Directorio del proyecto: $PROJECT_ROOT"

# Verificar que BMAD está instalado
if [ ! -d "_bmad" ]; then
    log_error "BMAD no detectado en este directorio."
    log_info "Asegúrate de estar en la raíz de un proyecto con BMAD instalado."
    log_info "Si BMAD no está instalado, visita: https://github.com/bmadcode/bmad-method"
    exit 1
fi

log_info "BMAD detectado ✓"

# Verificar si ya está instalado
if [ -d "_bmad/${MODULE_NAME}" ]; then
    log_warn "El módulo '${MODULE_NAME}' ya está instalado."
    read -p "¿Deseas actualizar/reinstalar? [s/N]: " confirm
    if [[ ! "$confirm" =~ ^[sS]$ ]]; then
        log_info "Instalación cancelada."
        exit 0
    fi
    log_info "Reinstalando módulo..."
    rm -rf "_bmad/${MODULE_NAME}"
fi

# Crear directorio del módulo
log_step "Creando directorio del módulo..."
mkdir -p "_bmad/${MODULE_NAME}/workflows"

# Determinar fuente de instalación
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ -d "${SCRIPT_DIR}/module" ]; then
    # Instalación local
    log_info "Instalando desde copia local..."
    SOURCE_DIR="${SCRIPT_DIR}"
else
    # Instalación remota - clonar repo
    log_info "Clonando repositorio..."
    TEMP_DIR=$(mktemp -d)
    git clone --depth 1 "${REPO_URL}.git" "$TEMP_DIR" 2>/dev/null || {
        log_error "Error clonando repositorio. Verifica la URL: ${REPO_URL}"
        exit 1
    }
    SOURCE_DIR="$TEMP_DIR"
fi

# Copiar workflows
log_step "Instalando workflows..."

# Orchestrate
if [ -d "${SOURCE_DIR}/module/workflows/orchestrate" ]; then
    cp -r "${SOURCE_DIR}/module/workflows/orchestrate" "_bmad/${MODULE_NAME}/workflows/"
    log_info "  ✓ orchestrate"
fi

# Exploratory QA
if [ -d "${SOURCE_DIR}/module/workflows/exploratory-qa" ]; then
    mkdir -p "_bmad/${MODULE_NAME}/workflows/testarch"
    cp -r "${SOURCE_DIR}/module/workflows/exploratory-qa" "_bmad/${MODULE_NAME}/workflows/testarch/"
    log_info "  ✓ testarch-exploratory-qa"
fi

# Copiar config del módulo
if [ -f "${SOURCE_DIR}/module/config.yaml" ]; then
    cp "${SOURCE_DIR}/module/config.yaml" "_bmad/${MODULE_NAME}/"
fi

# Copiar templates
log_step "Instalando templates..."
if [ -d "${SOURCE_DIR}/templates/worktree-claude-md" ]; then
    mkdir -p "templates"
    cp -r "${SOURCE_DIR}/templates/worktree-claude-md" "templates/"
    log_info "  ✓ worktree-claude-md templates (sm, dev, review, qa)"
fi

# Copiar scripts
log_step "Instalando scripts..."
if [ -f "${SOURCE_DIR}/scripts/setup-worktrees.sh" ]; then
    mkdir -p "scripts"
    cp "${SOURCE_DIR}/scripts/setup-worktrees.sh" "scripts/"
    chmod +x "scripts/setup-worktrees.sh"
    log_info "  ✓ setup-worktrees.sh"
fi

# Registrar workflows en manifest
log_step "Registrando workflows en manifest..."
MANIFEST="_bmad/_config/workflow-manifest.csv"

if [ -f "$MANIFEST" ]; then
    # Orchestrate
    if ! grep -q '"orchestrate"' "$MANIFEST"; then
        echo '"orchestrate","Coordinate multiple Claude Code sessions working in parallel using git worktrees and a shared sprint board","fede","_bmad/fede/workflows/orchestrate/workflow.yaml"' >> "$MANIFEST"
        log_info "  ✓ orchestrate registrado"
    else
        log_warn "  orchestrate ya está en manifest"
    fi

    # Exploratory QA
    if ! grep -q '"testarch-exploratory-qa"' "$MANIFEST"; then
        echo '"testarch-exploratory-qa","Automated exploratory QA using chrome-devtools MCP to detect console errors, orphan elements, broken links, 404 pages, accessibility issues, and network problems","fede","_bmad/fede/workflows/testarch/exploratory-qa/workflow.yaml"' >> "$MANIFEST"
        log_info "  ✓ testarch-exploratory-qa registrado"
    else
        log_warn "  testarch-exploratory-qa ya está en manifest"
    fi
else
    log_warn "Manifest no encontrado. Los workflows no se registraron automáticamente."
fi

# Crear comandos de Claude Code
log_step "Creando comandos de Claude Code..."
COMMANDS_DIR=".claude/commands/bmad/${MODULE_NAME}/workflows"
mkdir -p "$COMMANDS_DIR"

# Comando orchestrate
cat > "${COMMANDS_DIR}/orchestrate.md" << 'CMDEOF'
---
description: 'Coordinate multiple Claude Code sessions working in parallel using git worktrees and a shared sprint board'
---

IT IS CRITICAL THAT YOU FOLLOW THESE STEPS - while staying in character as the current agent persona you may have loaded:

<steps CRITICAL="TRUE">
1. Always LOAD the FULL @_bmad/core/tasks/workflow.xml
2. READ its entire contents - this is the CORE OS for EXECUTING the specific workflow-config @_bmad/fede/workflows/orchestrate/workflow.yaml
3. Pass the yaml path _bmad/fede/workflows/orchestrate/workflow.yaml as 'workflow-config' parameter to the workflow.xml instructions
4. Follow workflow.xml instructions EXACTLY as written to process and follow the specific workflow config and its instructions
5. Save outputs after EACH section when generating any documents from templates
</steps>
CMDEOF
log_info "  ✓ /bmad:fede:workflows:orchestrate"

# Comando exploratory-qa
cat > "${COMMANDS_DIR}/testarch-exploratory-qa.md" << 'CMDEOF'
---
description: 'Automated exploratory QA using chrome-devtools MCP to detect console errors, orphan elements, broken links, accessibility issues, and network problems'
---

IT IS CRITICAL THAT YOU FOLLOW THESE STEPS - while staying in character as the current agent persona you may have loaded:

<steps CRITICAL="TRUE">
1. Always LOAD the FULL @_bmad/core/tasks/workflow.xml
2. READ its entire contents - this is the CORE OS for EXECUTING the specific workflow-config @_bmad/fede/workflows/testarch/exploratory-qa/workflow.yaml
3. Pass the yaml path _bmad/fede/workflows/testarch/exploratory-qa/workflow.yaml as 'workflow-config' parameter to the workflow.xml instructions
4. Follow workflow.xml instructions EXACTLY as written to process and follow the specific workflow config and its instructions
5. Save outputs after EACH section when generating any documents from templates
</steps>
CMDEOF
log_info "  ✓ /bmad:fede:workflows:testarch-exploratory-qa"

# Actualizar .gitignore
log_step "Actualizando .gitignore..."
GITIGNORE=".gitignore"
if [ -f "$GITIGNORE" ]; then
    if ! grep -q "_bmad-output/orchestration" "$GITIGNORE"; then
        echo "" >> "$GITIGNORE"
        echo "# BMAD Fede Workflows" >> "$GITIGNORE"
        echo "_bmad-output/orchestration/" >> "$GITIGNORE"
        echo "_bmad-output/qa-config.yaml" >> "$GITIGNORE"
        echo "_bmad-output/qa-screenshots/" >> "$GITIGNORE"
        log_info "  ✓ Entradas agregadas a .gitignore"
    fi
fi

# Limpiar temp si se usó
if [ -n "$TEMP_DIR" ] && [ -d "$TEMP_DIR" ]; then
    rm -rf "$TEMP_DIR"
fi

# Guardar versión instalada
echo "$MODULE_VERSION" > "_bmad/${MODULE_NAME}/version.txt"

# Resumen
echo ""
echo "=============================================="
echo "  Instalación Completada"
echo "=============================================="
echo ""
echo "Módulo instalado: ${MODULE_NAME} v${MODULE_VERSION}"
echo ""
echo "Workflows disponibles:"
echo "  /bmad:fede:workflows:orchestrate"
echo "  /bmad:fede:workflows:testarch-exploratory-qa"
echo ""
echo "Próximos pasos:"
echo ""
echo "  1. Reinicia Claude Code para cargar los nuevos comandos"
echo ""
echo "  2. Para orquestación multi-sesión:"
echo "     ./scripts/setup-worktrees.sh    # Crear worktrees"
echo "     /orchestrate init               # Inicializar tablero"
echo ""
echo "  3. Para QA exploratorio:"
echo "     /testarch-exploratory-qa        # Ejecutar QA"
echo ""
echo "Documentación: ${REPO_URL}#readme"
echo ""
