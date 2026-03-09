#!/usr/bin/env bash

# lib.sh - Shared functions library
# Author: Víctor Casas Álvarez
# Date: 2026

# Description: Reusable functions used by the rest of the scripts.
#              Not executed directly, loaded with source.
# -------------------------------------------------------
# Colors to display messages on screen with color
# Only used in the terminal, not in log files
# -------------------------------------------------------
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
RESET='\033[0m'


# -------------------------------------------------------
# log_msg: writes a line to the log and also to the screen
# Usage: log_msg <LEVEL> <message> <log_file>
# Possible levels: INFO, WARN, ERROR, OK
# -------------------------------------------------------

log_msg() {

    local level="$1"
    local message="$2"
    local logfile="$3"

    #We get the current date and time to add them to the log
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')

    #We build the line with format: [date time] [level] message
    local line="[$timestamp] [$level] $message"

    #If a log file has been specified, we write the line to it
    if [[ -n "$logfile" ]]; then
        echo "$line" >> "$logfile"
    fi

    #We display the line on screen with the color according to the level
    case "$level" in
        INFO)  echo -e "${CYAN}$line${RESET}" ;;
        WARN)  echo -e "${YELLOW}$line${RESET}" ;;
        ERROR) echo -e "${RED}$line${RESET}" ;;
        OK)    echo -e "${GREEN}$line${RESET}" ;;
        *)     echo "$line" ;;
    esac
}


# -------------------------------------------------------
# check_command: checks that a command is installed
# Usage: check_command <command_name>
# Returns 0 if it exists, 1 if it does not exist
# -------------------------------------------------------

check_command() {

    local cmd="$1"

    #command -v checks if the command exists on the system
    if ! command -v "$cmd" &>/dev/null; then
        echo -e "${RED}[ERROR] '$cmd' is not installed or not found in PATH.${RESET}" >&2
        return 1
    fi
    return 0
}