#!/bin/bash

#rotate-logs.sh - Script de rotació i preservació de logs
# Author: Víctor Casas Álvarez
# Date: 2026

#Descripció: Comprimeix els logs antics i esborra els que superen un nombre màxim de dies.

#Ús: ./rotate-logs.sh -d <directori_logs> [-h]

source "$(dirname "$0")/lib.sh"          #Carrega lib.sh per tenir les funcions de log disponibles

LOG_DIR=""                               #Variable on es desa el directori de logs (de moment buida)
MAX_DIES=30                              #Nombre màxim de dies que es conserven els logs comprimits
LOGFILE=""                               #Variable on es desa el log de la pròpia rotació


#Funció que explica com es fa servir l'script
usage() {
    echo "Ús: $0 -d <directori_logs> -l <fitxer_log>"          #Es mostra la sintaxi bàsica
    echo ""
    echo "  -d   Directori on es troben els logs a rotar"       #Explica el paràmetre -d
    echo "  -l   Fitxer de log de la rotació"                   #Explica el paràmetre -l
    echo "  -h   Mostra aquesta ajuda i surt"                   #Explica el paràmetre -h
    exit 0                                                      #Surt amb 0 (no és un error)
}


#Bucle que llegeix els paràmetres que ha escrit l'usuari
while [[ $# -gt 0 ]]; do                 		#Mentre quedin paràmetres per llegir... continua:
    case "$1" in
        -d) LOG_DIR="$2"; shift 2 ;;     		#Si és -d, el valor següent és el directori de logs
        -l) LOGFILE="$2"; shift 2 ;;     		#Si és -l, el valor següent és el fitxer de log
        -h) usage ;;                     		#Si és -h, crida la funció d'ajuda
        *)                               		#Si és qualsevol altra cosa...
            echo "[ERROR] Paràmetre desconegut: $1"  	#avisa quin paràmetre és el problema
            usage                        		#i mostra l'ajuda
            ;;
    esac
done


#Comprovació de que l'usuari ha posat tots els paràmetres obligatoris
if [[ -z "$LOG_DIR" || -z "$LOGFILE" ]]; then  			#Si algun dels dos obligatoris està buit...
    echo "[ERROR] Falten paràmetres obligatoris (-d, -l)."      #avisa que falten
    usage                                			#i mostra l'ajuda
fi

if [[ ! -d "$LOG_DIR" ]]; then           			#Comprova si el directori de logs existeix
    echo "[ERROR] El directori de logs no existeix: $LOG_DIR"   #si no existeix avisa
    exit 1                               			#i surt amb error
fi


#Indica al log que la rotació ha començat
log_msg "INFO" "===== INICI DE LA ROTACIÓ DE LOGS =====" "$LOGFILE"
log_msg "INFO" "Directori: $LOG_DIR" "$LOGFILE"                 #Mostra quin directori s'està rotant


#Comprimeix tots els fitxers .log que no estiguin ja comprimits
log_msg "INFO" "Comprimint logs actuals..." "$LOGFILE"

for log in "$LOG_DIR"/*.log; do          				#Per cada fitxer .log que trobi al directori...
    if [[ -f "$log" ]]; then             				#comprova que és un fitxer real i no una ruta buida
        DATA=$(date '+%Y%m%d_%H%M%S')    				#Agafa la data i hora actuals per afegir-les al nom
        gzip -c "$log" > "${log%.log}_${DATA}.log.gz"  			#Comprimeix el log i li afegeix la data al nom
        > "$log"                         				#Buida el log original per començar de nou (no l'esborra)
        log_msg "OK" "Log comprimit: $(basename $log)" "$LOGFILE"  	#Confirma que s'ha comprimit
    fi
done


#Esborra els logs comprimits que superen el màxim de dies definit
log_msg "INFO" "Esborrant logs comprimits de més de $MAX_DIES dies..." "$LOGFILE"

find "$LOG_DIR" -name "*.log.gz" -mtime +$MAX_DIES -delete  #Busca i esborra fitxers .gz més antics que MAX_DIES dies
log_msg "OK" "Logs antics esborrats" "$LOGFILE"


#Indica al log que la rotació ha acabat correctament
log_msg "INFO" "===== FI DE LA ROTACIÓ DE LOGS =====" "$LOGFILE"
exit 0                                   #Surt amb codi 0 (cap error)
