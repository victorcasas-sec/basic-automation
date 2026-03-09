#!/bin/bash

#backup.sh - Script de còpia de seguretat incremental
#Descripció: Copia un directori origen a un destí de forma incremental, desa logs de tot i genera hashes sha256

#Ús: ./backup.sh -o <origen> -d <desti> -l <log> [--dry-run] [-h]

source "$(dirname "$0")/lib.sh"          #Carrega lib.sh per tenir les funcions de log disponibles

ORIGEN=""                                #Variable on es desa el directori origen (de moment buida)
DESTI=""                                 #Variable on es desa el directori desti (de moment buida)
LOGFILE=""                               #Variable on es desa la ruta del fitxer de log (de moment buida)
DRY_RUN=false                            #Variable que indica si estem en mode simulació (per defecte no)


LOCKFILE="/tmp/backup.lock"              		#Ruta del fitxer de bloqueig temporal

if [[ -e "$LOCKFILE" ]]; then            		#Si el lockfile ja existeix...
    echo "[ERROR] Ja hi ha una instància en execució."  #avisa que no es pot llançar una altre vegada un lockfile
    exit 1                               		#i surt amb 1 (error)
fi

touch "$LOCKFILE"                        		#Crea el lockfile per indicar que l'script ha començat
trap "rm -f '$LOCKFILE'" EXIT            		#Quan l'script acabi (bé o amb error) esborra el lockfile automàticament



#Funció que explica com es fa servir l'script
usage() {
    echo "Ús: $0 -o <origen> -d <desti> -l <fitxer_log> [--dry-run]"   	#Es mostra la sintaxi bàsica
    echo ""
    echo "  -o   Directori origen (el que vols copiar)"                 #Explica el paràmetre -o
    echo "  -d   Directori desti  (on es guardarà la còpia)"            #Explica el paràmetre -d
    echo "  -l   Fitxer de log    (on s'escriuen els registres)"        #Explica el paràmetre -l
    echo "  --dry-run   Simula el backup sense copiar res de veritat"   #Explica el paràmetre --dry-run
    echo "  -h          Mostra aquesta ajuda i surt"                    #Explica el paràmetre -h
    exit 0                                                              #Surt amb 0 (no és un error)
}



#Bucle que llegeix els paràmetres que ha escrit l'usuari i els assigna a les variables
while [[ $# -gt 0 ]]; do                 		#Mentre quedin paràmetres per llegir... continua amb lo següent:
    case "$1" in
        -o) ORIGEN="$2"; shift 2 ;;      		#Si és -o, el valor següent és l'origen, avança 2 posicions
        -d) DESTI="$2"; shift 2 ;;       		#Si és -d, el valor següent és el desti, avança 2 posicions
        -l) LOGFILE="$2"; shift 2 ;;     		#Si és -l, el valor següent és el log, avança 2 posicions
        --dry-run) DRY_RUN=true; shift ;; 		#Si és --dry-run, activem la simulació i avança 1 posició
        -h) usage ;;                     		#Si és -h, crida la funció d'ajuda
        *)                               		#Si és qualsevol altra cosa que no s'ha definit...
            echo "[ERROR] Paràmetre desconegut: $1"  	#avisa a l'usuari quin paràmetre és el problema
            usage                        		#i mostra l'ajuda per revisar el input
            ;;
    esac
done



#Comprovació de que l'usuari ha posat tots els paràmetres obligatoris
if [[ -z "$ORIGEN" || -z "$DESTI" || -z "$LOGFILE" ]]; then  	#Si algun dels tres obligatoris està buit...
    echo "[ERROR] Falten paràmetres obligatoris (-o, -d, -l)."  #avisa quins falten...
    usage                                			#i mostra l'ajuda
fi

if [[ ! -d "$ORIGEN" ]]; then            			#Comprova si el directori origen existeix al sistema
    echo "[ERROR] El directori origen no existeix: $ORIGEN"  	#i si no existeix avisa a l'usuari
    exit 1                               			#Surt amb 1 (error)
fi



#Es crean els directoris necessaris si no existeixen
mkdir -p "$DESTI"                        #Crea el directori desti si no existeix
chmod 700 "$DESTI"                       #Dona permisos al direcotir (només usuariproves hi pot accedir)
mkdir -p "$(dirname "$LOGFILE")"         #Crea el directori del fitxer de log per si no existeix



#S'escriu al log que el backup està començat i amb quins paràmetres
log_msg "INFO" "===== INICI DEL BACKUP =====" "$LOGFILE"   			#Indica l'inici al log
log_msg "INFO" "Origen: $ORIGEN" "$LOGFILE"                			#Mostra l'origen
log_msg "INFO" "Desti:  $DESTI"  "$LOGFILE"                			#Mostra el desti


if [[ "$DRY_RUN" == true ]]; then        					#Comprova si l'usuari ha activat el dry-run...
    log_msg "WARN" "Mode DRY-RUN actiu: simulació, no es copia res" "$LOGFILE"  #i si és així, ho indica al log
fi



#Prepara les opcions amb les que s'executarà rsync
RSYNC_OPTS="-av --delete"               			#-a conserva permisos i dates, -v mostra el progrés, --delete esborra fitxers

if [[ "$DRY_RUN" == true ]]; then        			#Si s'està en mode de simulació...
    RSYNC_OPTS="$RSYNC_OPTS --dry-run"   			#afegeix dry-run a rsync perquè no faci realment còpies
fi

rsync $RSYNC_OPTS "$ORIGEN/" "$DESTI/" >> "$LOGFILE" 2>&1  	#Executa rsync i desa tota la sortida al log
RSYNC_EXIT=$?                            			#Desa el codi de sortida de rsync



#Comprova si rsync ha funcionat correctament o si ha tingut problemes
if [[ $RSYNC_EXIT -ne 0 ]]; then         				#Si el codi de sortida és diferent a 0 (error)...
    log_msg "ERROR" "rsync ha fallat amb codi: $RSYNC_EXIT" "$LOGFILE"  #Mostra l'error al log
    log_msg "INFO"  "===== FI DEL BACKUP (AMB ERRORS) =====" "$LOGFILE" #Marca el final amb error
    exit 1                               				#I surt amb codi 1
fi

log_msg "OK" "rsync ha acabat correctament" "$LOGFILE"      		#I si ha anat bé... ho escriu al log



#Generea els sha256 dels fitxers copiats com a evidència
if [[ "$DRY_RUN" == false ]]; then       			#Si no s'ha activat el dry-run...

    HASHFILE="$DESTI/hashes_sha256.txt"  			#Defineix on es desarà el fitxer amb els hashes

    log_msg "INFO" "Generant hashes sha256..." "$LOGFILE"   	#Indica al log que es generent els hashes

    find "$DESTI" -type f ! -name "hashes_sha256.txt" | xargs sha256sum > "$HASHFILE" 2>> "$LOGFILE"          	#Busca tots els fitxers i calcula el sha256 de tots, desant-ho tot al fitxer de hashes

    chmod 600 "$HASHFILE"                			#Dona permisos al fitxer de hashes a usuariproves

    log_msg "OK" "Hashes guardats a: $HASHFILE" "$LOGFILE"  	#Confirma dins el log que els hashes s'han desat
fi


log_msg "INFO" "===== FI DEL BACKUP (CORRECTE) =====" "$LOGFILE"  	#Indica el final
exit 0                                   				#Surt amb codi 0 (cap error)
