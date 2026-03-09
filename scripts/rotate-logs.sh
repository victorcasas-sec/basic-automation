#!/bin/bash

#rotate-logs.sh - Log rotation and preservation script
# Author: Víctor Casas Álvarez
# Date: 2026

#Description: Compresses old logs and deletes those that exceed a maximum number of days.
#Usage: ./rotate-logs.sh -d <log_directory> [-h]



source "$(dirname "$0")/lib.sh"          #Loads lib.sh to have the log functions available
LOG_DIR=""                               #Variable where the log directory is stored (empty for now)
MAX_DIES=30                              #Maximum number of days that compressed logs are kept
LOGFILE=""                               #Variable where the rotation's own log is stored



#Function that explains how the script is used
usage() {
    echo "Usage: $0 -d <log_directory> -l <log_file>"                   #Shows the basic syntax
    echo ""
    echo "  -d   Directory where the logs to rotate are located"        #Explains the -d parameter
    echo "  -l   Rotation log file"                                     #Explains the -l parameter
    echo "  -h   Shows this help and exits"                             #Explains the -h parameter
    exit 0                                                              #Exits with 0 (not an error)
}



#Loop that reads the parameters entered by the user
while [[ $# -gt 0 ]]; do                 		    #While there are parameters left to read... continue:
    case "$1" in
        -d) LOG_DIR="$2"; shift 2 ;;     		    #If it is -d, the next value is the log directory
        -l) LOGFILE="$2"; shift 2 ;;     		    #If it is -l, the next value is the log file
        -h) usage ;;                     		    #If it is -h, calls the help function
        *)                               		    #If it is anything else...
            echo "[ERROR] Unknown parameter: $1"  	#warns which parameter is the problem
            usage                        		    #and shows the help
            ;;
    esac
done



#Check that the user has entered all the mandatory parameters
if [[ -z "$LOG_DIR" || -z "$LOGFILE" ]]; then  			        #If any of the two mandatory ones is empty...
    echo "[ERROR] Missing mandatory parameters (-d, -l)."       #warns that they are missing
    usage                                			            #and shows the help
fi
if [[ ! -d "$LOG_DIR" ]]; then           			            #Checks if the log directory exists
    echo "[ERROR] Log directory does not exist: $LOG_DIR"       #if it does not exist, warns
    exit 1                               			            #and exits with error
fi



#Indicates in the log that the rotation has started
log_msg "INFO" "===== LOG ROTATION START =====" "$LOGFILE"
log_msg "INFO" "Directory: $LOG_DIR" "$LOGFILE"                 #Shows which directory is being rotated


#Compresses all .log files that are not already compressed
log_msg "INFO" "Compressing current logs..." "$LOGFILE"
for log in "$LOG_DIR"/*.log; do          				                #For each .log file found in the directory...
    if [[ -f "$log" ]]; then             				                #checks that it is a real file and not an empty path
        DATA=$(date '+%Y%m%d_%H%M%S')    				                #Gets the current date and time to add them to the name
        gzip -c "$log" > "${log%.log}_${DATA}.log.gz"  			        #Compresses the log and adds the date to the name
        > "$log"                         				                #Empties the original log to start fresh (does not delete it)
        log_msg "OK" "Compressed log: $(basename $log)" "$LOGFILE"  	#Confirms that it has been compressed
    fi
done


#Deletes compressed logs that exceed the defined maximum number of days
log_msg "INFO" "Deleting compressed logs older than $MAX_DIES days..." "$LOGFILE"
find "$LOG_DIR" -name "*.log.gz" -mtime +$MAX_DIES -delete                          #Finds and deletes .gz files older than MAX_DIES days
log_msg "OK" "Old logs deleted" "$LOGFILE"


#Indicates in the log that the rotation has ended successfully
log_msg "INFO" "===== LOG ROTATION END =====" "$LOGFILE"
exit 0                                                      #Exits with code 0 (no error)