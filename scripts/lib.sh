#!/usr/bin/env bash
# lib.sh - Llibreria de funcions compartides
# Autors: [Nom1] [Nom2]
# Data: 2026
# Descripció: Funcions reutilitzables que fan servir la resta de scripts.
#             No s'executa directament, es carrega amb source.

# -------------------------------------------------------
# Colors per mostrar missatges per pantalla amb color
# Només s'usen a la terminal, no als fitxers de log
# -------------------------------------------------------
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
RESET='\033[0m'

# -------------------------------------------------------
# log_msg: escriu una línia al log i també per pantalla
# Ús: log_msg <NIVELL> <missatge> <fitxer_log>
# Nivells possibles: INFO, WARN, ERROR, OK
# -------------------------------------------------------
log_msg() {
    local level="$1"
    local message="$2"
    local logfile="$3"

    # Agafem la data i hora actuals per posar-les al log
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    # Construïm la línia amb format: [data hora] [nivell] missatge
    local line="[$timestamp] [$level] $message"

    # Si s'ha indicat un fitxer de log, hi escrivim la línia
    if [[ -n "$logfile" ]]; then
        echo "$line" >> "$logfile"
    fi

    # Mostrem la línia per pantalla amb el color segons el nivell
    case "$level" in
        INFO)  echo -e "${CYAN}$line${RESET}" ;;
        WARN)  echo -e "${YELLOW}$line${RESET}" ;;
        ERROR) echo -e "${RED}$line${RESET}" ;;
        OK)    echo -e "${GREEN}$line${RESET}" ;;
        *)     echo "$line" ;;
    esac
}

# -------------------------------------------------------
# check_command: comprova que una ordre està instal·lada
# Ús: check_command <nom_ordre>
# Retorna 0 si existeix, 1 si no existeix
# -------------------------------------------------------
check_command() {
    local cmd="$1"
    # command -v busca si l'ordre existeix al sistema
    if ! command -v "$cmd" &>/dev/null; then
        echo -e "${RED}[ERROR] '$cmd' no està instal·lat o no es troba al PATH.${RESET}" >&2
        return 1
    fi
    return 0
}
