#!/bin/bash

#monitor.sh - Script de monitoratge i detecció bàsica d'anomalies
# Author: Víctor Casas Álvarez
# Date: 2026

#Descripció: Comprova l'estat del sistema (disc, CPU, memòria i autenticació) i registra qualsevol anomalia al log.

#Ús: ./monitor.sh -l <log> [-h]

source "$(dirname "$0")/lib.sh"          #Carrega lib.sh per tenir les funcions de log disponibles

LOGFILE=""                               #Variable on es desa la ruta del fitxer de log (de moment buida)
DISC_LLINDAR=80                          #Llindar d'ús de disc (per defecte 80%)
CPU_LLINDAR=90                           #Llindar d'ús de CPU (per defecte 90%)
MEM_LLINDAR=90                           #Llindar d'ús de memòria (per defecte 90%)



#Funció que explica com es fa servir l'script
usage() {
    echo "Ús: $0 -l <fitxer_log>"                               #Es mostra la sintaxi bàsica
    echo ""
    echo "  -l   Fitxer de log (on s'escriuen els registres)"   #Explica el paràmetre -l
    echo "  -h   Mostra aquesta ajuda i surt"                   #Explica el paràmetre -h
    exit 0                                                      #Surt amb 0 (no error)
}



#Bucle que llegeix els paràmetres que ha escrit l'usuari
while [[ $# -gt 0 ]]; do                 		#Mentre quedin paràmetres per llegir... continua:
    case "$1" in
        -l) LOGFILE="$2"; shift 2 ;;     		#Si és -l, el valor següent és el fitxer de log
        -h) usage ;;                     		#Si és -h, crida la funció d'ajuda
        *)                               		#Si és qualsevol altra cosa...
            echo "[ERROR] Paràmetre desconegut: $1"  	#avisa que no reconeix el paràmetre
            usage                        		#i mostra l'ajuda
            ;;
    esac
done



#Comprovació de que l'usuari ha posat el paràmetre obligatori
if [[ -z "$LOGFILE" ]]; then             		#Si el log està buit...
    echo "[ERROR] Falta el paràmetre obligatori (-l)."  #avisa que falta
    usage                                		#i mostra l'ajuda
fi

mkdir -p "$(dirname "$LOGFILE")"         		#Crea el directori del fitxer de log per si no existeix



#Indica al log que el monitoratge ha començat
log_msg "INFO" "===== INICI DEL MONITORATGE =====" "$LOGFILE"



#Comprova l'espai en disc de totes les particions del sistema
log_msg "INFO" "Comprovant espai en disc..." "$LOGFILE"

DF_OUTPUT=$(df -h | tail -n +2)          							#Executa df per obtenir l'ús de disc de totes les particions i elimina la capçalera (per pura estèticva)

while read -r line; do                   							#Llegeix línia a línia el resultat de df
    USAGE=$(echo "$line" | awk '{print $5}' | tr -d '%')  					#Agafa el percentatge d'ús i treu el símbol %
    MOUNT=$(echo "$line" | awk '{print $6}')              					#Agafa el punt de muntatge de la partició

    if [[ "$USAGE" -ge "$DISC_LLINDAR" ]]; then           					#Si l'ús supera el llindar definit...
        log_msg "WARN" "Disc: $MOUNT al ${USAGE}% (llindar: ${DISC_LLINDAR}%)" "$LOGFILE"  	#avisa al log
        logger -t monitor.sh "WARN: Disc $MOUNT al ${USAGE}%"  					#envia l'avís també al log del sistema
    else
        log_msg "INFO" "Disc: $MOUNT al ${USAGE}% (correcte)" "$LOGFILE"  			#si no, ho registra com a correcte
    fi
done <<< "$DF_OUTPUT"                    							#Passa el resultat de df al bucle línia a línia



#Comprova l'ús de CPU del sistema
log_msg "INFO" "Comprovant ús de CPU..." "$LOGFILE"

CPU_IDLE=$(top -bn1 | grep "Cpu(s)" | awk '{print $8}' | tr -d '%')  			#Agafa el percentatge de CPU lliure
CPU_USAGE=$(echo "100 - $CPU_IDLE" | bc)                              			#Calcula l'ús real restant el lliure a 100

if (( $(echo "$CPU_USAGE >= $CPU_LLINDAR" | bc -l) )); then  				#Si l'ús de CPU supera el llindar...
    log_msg "WARN" "CPU al ${CPU_USAGE}% (llindar: ${CPU_LLINDAR}%)" "$LOGFILE"  	#avisa al log
    logger -t monitor.sh "WARN: CPU al ${CPU_USAGE}%"         				#envia l'avís també al log del sistema
else
    log_msg "INFO" "CPU al ${CPU_USAGE}% (correcte)" "$LOGFILE"
fi


#Comprova l'ús de memòria RAM del sistema
log_msg "INFO" "Comprovant ús de memòria..." "$LOGFILE"

MEM_TOTAL=$(free | grep Mem | awk '{print $2}')   					#Agafa la memòria total disponible
MEM_USADA=$(free | grep Mem | awk '{print $3}')   					#Agafa la memòria que s'està fent servir
MEM_PCT=$(( MEM_USADA * 100 / MEM_TOTAL ))        					#Calcula el percentatge d'ús

if [[ "$MEM_PCT" -ge "$MEM_LLINDAR" ]]; then      					#Si l'ús de memòria supera el llindar...
    log_msg "WARN" "Memòria al ${MEM_PCT}% (llindar: ${MEM_LLINDAR}%)" "$LOGFILE"  	#avisa al log
    logger -t monitor.sh "WARN: Memòria al ${MEM_PCT}%"       				#envia l'avís també al log del sistema
else
    log_msg "INFO" "Memòria al ${MEM_PCT}% (correcte)" "$LOGFILE"
fi


#Comprova els últims accessos al sistema mirant els logs d'autenticació
log_msg "INFO" "Comprovant registres d'autenticació..." "$LOGFILE"

if [[ -f "/var/log/auth.log" ]]; then             				#Comprova si el fitxer auth.log existeix al sistema
    INTENTS=$(grep -c "Failed password" /var/log/auth.log 2>/dev/null)  	#Compta quants intents fallits hi ha
    log_msg "INFO" "Intents d'accés fallits trobats: $INTENTS" "$LOGFILE"  	#Ho registra al log

    if [[ "$INTENTS" -gt 10 ]]; then              				#Si hi ha més de 10 intents incorrectes...
        log_msg "WARN" "Nombre elevat d'intents fallits: $INTENTS" "$LOGFILE"  	#ho indica al log
    fi
else
    log_msg "WARN" "No s'ha trobat /var/log/auth.log" "$LOGFILE"  		#Si no existeix el fitxer ho indica
fi



#Indica al log que el monitoratge ha acabat correctament
log_msg "INFO" "===== FI DEL MONITORATGE =====" "$LOGFILE"
exit 0                                   #Surt amb codi 0 (no error)
