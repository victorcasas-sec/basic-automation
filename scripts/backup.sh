#!/bin/bash

#backup.sh - Incremental backup script
# Author: Víctor Casas Álvarez
# Date: 2026

#Description: Copies a source directory to a destination incrementally, saves logs of everything and generates sha256 hashes

#Usage: ./backup.sh -o <source> -d <destination> -l <log> [--dry-run] [-h]



source "$(dirname "$0")/lib.sh"                                 #Loads lib.sh to have the log functions available

ORIGEN=""                                                       #Variable where the source directory is stored (empty for now)
DESTI=""                                                        #Variable where the destination directory is stored (empty for now)
LOGFILE=""                                                      #Variable where the log file path is stored (empty for now)
DRY_RUN=false                                                   #Variable that indicates if we are in simulation mode (false by default)


LOCKFILE="/tmp/backup.lock"              		                #Path of the temporary lock file

if [[ -e "$LOCKFILE" ]]; then            		                #If the lockfile already exists...
    echo "[ERROR] There is already an instance running."        #warns that the lockfile cannot be launched again
    exit 1                               		                #and exits with 1 (error)
fi

touch "$LOCKFILE"                        		                #Creates the lockfile to indicate that the script has started
trap "rm -f '$LOCKFILE'" EXIT            		                #When the script ends (successfully or with error) deletes the lockfile automatically



#Function that explains how the script is used
usage() {
    echo "Usage: $0 -o <source> -d <destination> -l <log_file> [--dry-run]"   	    #Shows the basic syntax
    echo ""
    echo "  -o   Source directory (the one you want to copy)"                       #Explains the -o parameter
    echo "  -d   Destination directory  (where the copy will be saved)"             #Explains the -d parameter
    echo "  -l   Log file    (where the records are written)"                       #Explains the -l parameter
    echo "  --dry-run   Simulates the backup without copying anything for real"     #Explains the --dry-run parameter
    echo "  -h          Shows this help and exits"                                  #Explains the -h parameter
    exit 0                                                                          #Exits with 0 (not an error)
}



#Loop that reads the parameters entered by the user and assigns them to the variables
while [[ $# -gt 0 ]]; do                 		        #While there are parameters left to read... continue with the following:
    case "$1" in
        -o) ORIGEN="$2"; shift 2 ;;      		        #If it is -o, the next value is the source, advances 2 positions
        -d) DESTI="$2"; shift 2 ;;       		        #If it is -d, the next value is the destination, advances 2 positions
        -l) LOGFILE="$2"; shift 2 ;;     		        #If it is -l, the next value is the log, advances 2 positions
        --dry-run) DRY_RUN=true; shift ;; 		        #If it is --dry-run, enables simulation and advances 1 position
        -h) usage ;;                     		        #If it is -h, calls the help function
        *)                               		        #If it is anything else that has not been defined...
            echo "[ERROR] Unknown parameter: $1"  	    #warns the user which parameter is the problem
            usage                        		        #and shows the help to review the input
            ;;
    esac
done



#Check that the user has entered all the mandatory parameters
if [[ -z "$ORIGEN" || -z "$DESTI" || -z "$LOGFILE" ]]; then  	#If any of the three mandatory ones is empty...
    echo "[ERROR] Missing mandatory parameters (-o, -d, -l)."   #warns which ones are missing...
    usage                                			            #and shows the help
fi

if [[ ! -d "$ORIGEN" ]]; then            			            #Checks if the source directory exists on the system
    echo "[ERROR] Source directory does not exist: $ORIGEN"  	#and if it does not exist warns the user
    exit 1                               			            #Exits with 1 (error)
fi



#Required directories are created if they do not exist
mkdir -p "$DESTI"                        #Creates the destination directory if it does not exist
chmod 700 "$DESTI"                       #Gives permissions to the directory (only usuariproves can access it)
mkdir -p "$(dirname "$LOGFILE")"         #Creates the log file directory in case it does not exist



#Writes to the log that the backup has started and with which parameters
log_msg "INFO" "===== BACKUP START =====" "$LOGFILE"   			    #Indicates the start in the log
log_msg "INFO" "Source: $ORIGEN" "$LOGFILE"                		    #Shows the source
log_msg "INFO" "Destination:  $DESTI"  "$LOGFILE"                	#Shows the destination


if [[ "$DRY_RUN" == true ]]; then        					                        #Checks if the user has enabled dry-run...
    log_msg "WARN" "DRY-RUN mode active: simulation, nothing is copied" "$LOGFILE"  #and if so, indicates it in the log
fi



#Prepares the options with which rsync will be executed
RSYNC_OPTS="-av --delete"               			#-a preserves permissions and dates, -v shows progress, --delete removes files

if [[ "$DRY_RUN" == true ]]; then        			#If simulation mode is active...
    RSYNC_OPTS="$RSYNC_OPTS --dry-run"   			#adds dry-run to rsync so it does not actually make copies
fi

rsync $RSYNC_OPTS "$ORIGEN/" "$DESTI/" >> "$LOGFILE" 2>&1  	#Executes rsync and saves all output to the log
RSYNC_EXIT=$?                            			        #Saves the exit code of rsync



#Checks if rsync worked correctly or if it had problems
if [[ $RSYNC_EXIT -ne 0 ]]; then         				                #If the exit code is different from 0 (error)...
    log_msg "ERROR" "rsync failed with code: $RSYNC_EXIT" "$LOGFILE"    #Shows the error in the log
    log_msg "INFO"  "===== BACKUP END (WITH ERRORS) =====" "$LOGFILE"   #Marks the end with error
    exit 1                               				                #And exits with code 1
fi

log_msg "OK" "rsync completed successfully" "$LOGFILE"      		    #And if it went well... writes it to the log



#Generates the sha256 of the copied files as evidence
if [[ "$DRY_RUN" == false ]]; then       			                                                    #If dry-run has not been enabled...

    HASHFILE="$DESTI/hashes_sha256.txt"  			                                                    #Defines where the file with the hashes will be saved

    log_msg "INFO" "Generating sha256 hashes..." "$LOGFILE"   	                                        #Indicates in the log that hashes are being generated

    find "$DESTI" -type f ! -name "hashes_sha256.txt" | xargs sha256sum > "$HASHFILE" 2>> "$LOGFILE"    #Finds all files and calculates the sha256 of all of them, saving everything to the hashes file

    chmod 600 "$HASHFILE"                			                                                    #Gives permissions to the hashes file to usuariproves

    log_msg "OK" "Hashes saved to: $HASHFILE" "$LOGFILE"  	                                            #Confirms in the log that the hashes have been saved
fi


log_msg "INFO" "===== BACKUP END (SUCCESSFUL) =====" "$LOGFILE"  	#Indicates the end
exit 0                                   				            #Exits with code 0 (no error)