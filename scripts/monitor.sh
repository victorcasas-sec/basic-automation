#!/bin/bash

#monitor.sh - System monitoring and basic anomaly detection script
# Author: Víctor Casas Álvarez
# Date: 2026

#Description: Checks the system status (disk, CPU, memory and authentication) and logs any anomaly.

#Usage: ./monitor.sh -l <log> [-h]

source "$(dirname "$0")/lib.sh"          #Loads lib.sh to have the log functions available

LOGFILE=""                               #Variable where the log file path is stored (empty for now)
DISC_LLINDAR=80                          #Disk usage threshold (80% by default)
CPU_LLINDAR=90                           #CPU usage threshold (90% by default)
MEM_LLINDAR=90                           #Memory usage threshold (90% by default)



#Function that explains how the script is used
usage() {
    echo "Usage: $0 -l <log_file>"                                  #Shows the basic syntax
    echo ""
    echo "  -l   Log file (where the records are written)"          #Explains the -l parameter
    echo "  -h   Shows this help and exits"                         #Explains the -h parameter
    exit 0                                                          #Exits with 0 (no error)
}



#Loop that reads the parameters entered by the user
while [[ $# -gt 0 ]]; do                 		    #While there are parameters left to read... continue:
    case "$1" in
        -l) LOGFILE="$2"; shift 2 ;;     		    #If it is -l, the next value is the log file
        -h) usage ;;                     		    #If it is -h, calls the help function
        *)                               		    #If it is anything else...
            echo "[ERROR] Unknown parameter: $1"  	#warns that the parameter is not recognized
            usage                        		    #and shows the help
            ;;
    esac
done



#Check that the user has entered the mandatory parameter
if [[ -z "$LOGFILE" ]]; then             		        #If the log is empty...
    echo "[ERROR] Missing mandatory parameter (-l)."    #warns that it is missing
    usage                                		        #and shows the help
fi

mkdir -p "$(dirname "$LOGFILE")"         		        #Creates the log file directory in case it does not exist



#Indicates in the log that monitoring has started
log_msg "INFO" "===== MONITORING START =====" "$LOGFILE"



#Checks the disk space of all system partitions
log_msg "INFO" "Checking disk space..." "$LOGFILE"

DF_OUTPUT=$(df -h | tail -n +2)          							                            #Runs df to get disk usage of all partitions and removes the header (for aesthetics)

while read -r line; do                   							                            #Reads the df output line by line
    USAGE=$(echo "$line" | awk '{print $5}' | tr -d '%')  					                    #Gets the usage percentage and removes the % symbol
    MOUNT=$(echo "$line" | awk '{print $6}')              					                    #Gets the mount point of the partition

    if [[ "$USAGE" -ge "$DISC_LLINDAR" ]]; then           					                    #If usage exceeds the defined threshold...
        log_msg "WARN" "Disk: $MOUNT at ${USAGE}% (threshold: ${DISC_LLINDAR}%)" "$LOGFILE"  	#warns in the log
        logger -t monitor.sh "WARN: Disk $MOUNT at ${USAGE}%"  					                #also sends the warning to the system log
    else
        log_msg "INFO" "Disk: $MOUNT at ${USAGE}% (ok)" "$LOGFILE"  				            #if not, records it as correct
    fi
done <<< "$DF_OUTPUT"                    							                            #Passes the df output to the loop line by line



#Checks the CPU usage of the system
log_msg "INFO" "Checking CPU usage..." "$LOGFILE"

CPU_IDLE=$(top -bn1 | grep "Cpu(s)" | awk '{print $8}' | tr -d '%')  			                #Gets the idle CPU percentage
CPU_USAGE=$(echo "100 - $CPU_IDLE" | bc)                              			                #Calculates the actual usage by subtracting idle from 100

if (( $(echo "$CPU_USAGE >= $CPU_LLINDAR" | bc -l) )); then  				                    #If CPU usage exceeds the threshold...
    log_msg "WARN" "CPU at ${CPU_USAGE}% (threshold: ${CPU_LLINDAR}%)" "$LOGFILE"  	            #warns in the log
    logger -t monitor.sh "WARN: CPU at ${CPU_USAGE}%"         				                    #also sends the warning to the system log
else
    log_msg "INFO" "CPU at ${CPU_USAGE}% (ok)" "$LOGFILE"
fi


#Checks the RAM memory usage of the system
log_msg "INFO" "Checking memory usage..." "$LOGFILE"

MEM_TOTAL=$(free | grep Mem | awk '{print $2}')   					                    #Gets the total available memory
MEM_USADA=$(free | grep Mem | awk '{print $3}')   					                    #Gets the memory currently in use
MEM_PCT=$(( MEM_USADA * 100 / MEM_TOTAL ))        					                    #Calculates the usage percentage

if [[ "$MEM_PCT" -ge "$MEM_LLINDAR" ]]; then      					                    #If memory usage exceeds the threshold...
    log_msg "WARN" "Memory at ${MEM_PCT}% (threshold: ${MEM_LLINDAR}%)" "$LOGFILE"  	#warns in the log
    logger -t monitor.sh "WARN: Memory at ${MEM_PCT}%"       				            #also sends the warning to the system log
else
    log_msg "INFO" "Memory at ${MEM_PCT}% (ok)" "$LOGFILE"
fi


#Checks the latest system access by looking at the authentication logs
log_msg "INFO" "Checking authentication records..." "$LOGFILE"

if [[ -f "/var/log/auth.log" ]]; then             				                #Checks if the auth.log file exists on the system
    INTENTS=$(grep -c "Failed password" /var/log/auth.log 2>/dev/null)  	    #Counts how many failed attempts there are
    log_msg "INFO" "Failed access attempts found: $INTENTS" "$LOGFILE"  	    #Records it in the log

    if [[ "$INTENTS" -gt 10 ]]; then              				                #If there are more than 10 failed attempts...
        log_msg "WARN" "High number of failed attempts: $INTENTS" "$LOGFILE"  	#indicates it in the log
    fi
else
    log_msg "WARN" "/var/log/auth.log not found" "$LOGFILE"  			        #If the file does not exist, indicates it
fi



#Indicates in the log that monitoring has ended successfully
log_msg "INFO" "===== MONITORING END =====" "$LOGFILE"
exit 0                                                  #Exits with code 0 (no error)