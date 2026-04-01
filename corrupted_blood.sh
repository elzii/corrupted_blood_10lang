#!/usr/bin/env bash

PLAYERS=150; RANGE=30; CONCENTRATION="spread"; GRID=300; INTERVAL=3; TRAP=0

print_help() {
    echo "Corrupted Blood Simulator (Bash)"
    echo "  --players <int>       Number of players (default: 150)"
    echo "  --range <int>         Infection spread radius (default: 30)"
    echo "  --concentration <str> 'spread' or 'condensed' (default: spread)"
    echo "  --interval <int>      Seconds between plague spreads (default: 3)"
    echo "  --trap                Confine players to the grid bounds"
    echo "  --help                Show this help menu"
    exit 0
}

while [[ "$#" -gt 0 ]]; do
    case $1 in
        --help) print_help ;;
        --players) PLAYERS="$2"; shift ;;
        --range) RANGE="$2"; shift ;;
        --concentration) CONCENTRATION="$2"; shift ;;
        --interval) INTERVAL="$2"; shift ;;
        --trap) TRAP=1 ;;
    esac
    shift
done

px=(); py=(); state=(); timer=(); old_tx=(); old_ty=(); RANGE_SQ=$(( RANGE * RANGE )); DEATH_TIME=15

for ((i=0; i<PLAYERS; i++)); do
    if [[ "$CONCENTRATION" == "condensed" ]]; then
        px[i]=$(( 100 + RANDOM % 100 )); py[i]=$(( 100 + RANDOM % 100 ))
    else
        px[i]=$(( RANDOM % GRID )); py[i]=$(( RANDOM % GRID ))
    fi
    state[i]=0; timer[i]=0; old_tx[i]=-1; old_ty[i]=-1
done
state[0]=1; timer[0]=$DEATH_TIME; ticks=0
tput civis; printf "\033[2J"; trap "tput cnorm; clear; exit" SIGINT SIGTERM
LAST_COLS=$(tput cols); LAST_LINES=$(tput lines)

while true; do
    COLS=$(tput cols); LINES=$(tput lines)
    if (( COLS != LAST_COLS || LINES != LAST_LINES )); then
        printf "\033[2J"; LAST_COLS=$COLS; LAST_LINES=$LINES
        for ((i=0; i<PLAYERS; i++)); do old_tx[i]=-1; old_ty[i]=-1; done
    fi
    
    MOVE=$(( ticks % 5 == 0 ? 1 : 0 )); SPREAD=$(( ticks > 0 && ticks % (INTERVAL * 5) == 0 ? 1 : 0 ))
    
    for ((i=0; i<PLAYERS; i++)); do
        if (( state[i] != 2 )); then
            if (( MOVE == 1 )); then
                px[i]=$(( px[i] + (RANDOM % 7) - 3 )); py[i]=$(( py[i] + (RANDOM % 7) - 3 ))
                if (( TRAP == 1 )); then
                    (( px[i] < 0 )) && px[i]=0; (( px[i] >= GRID )) && px[i]=$((GRID - 1))
                    (( py[i] < 0 )) && py[i]=0; (( py[i] >= GRID )) && py[i]=$((GRID - 1))
                fi
            fi
            if (( state[i] == 1 )); then ((timer[i]--)); [[ ${timer[i]} -le 0 ]] && state[i]=2; fi
        fi
    done

    declare -a at_risk; for ((i=0; i<PLAYERS; i++)); do at_risk[i]=0; done
    for ((i=0; i<PLAYERS; i++)); do
        if (( state[i] == 0 )); then
            for ((j=0; j<PLAYERS; j++)); do
                if (( state[j] != 0 )) && (( (px[i]-px[j])*(px[i]-px[j]) + (py[i]-py[j])*(py[i]-py[j]) <= RANGE_SQ )); then
                    at_risk[i]=1; if (( SPREAD == 1 )); then state[i]=1; timer[i]=$DEATH_TIME; fi; break
                fi
            done
        fi
    done

    out=""; UIP=0; UIA=0; UII=0; UIX=0; GINF=0; ESC=0
    for ((i=0; i<PLAYERS; i++)); do
        (( state[i] == 1 )) && ((GINF++))
        if (( px[i] < 0 || px[i] >= GRID || py[i] < 0 || py[i] >= GRID )); then
            (( state[i] == 0 )) && ((ESC++))
        else
            ((UIP++))
            tx=$(( (px[i] * COLS) / GRID )); ty=$(( (py[i] * LINES) / GRID ))
            if (( tx >= 0 && tx < COLS && ty >= 0 && ty < LINES )); then
                if (( old_tx[i] != -1 && (old_tx[i] != tx || old_ty[i] != ty) )); then out+="\033[$((old_ty[i]+1));$((old_tx[i]+1))H "; fi
                if (( state[i] == 0 )); then
                    ((UIA++)); if (( at_risk[i] == 1 )); then out+="\033[$((ty+1));$((tx+1))H\033[35mO\033[0m"; else out+="\033[$((ty+1));$((tx+1))H\033[32mO\033[0m"; fi
                elif (( state[i] == 1 )); then ((UII++)); out+="\033[$((ty+1));$((tx+1))H\033[33m*\033[0m"
                elif (( state[i] == 2 )); then ((UIX++)); out+="\033[$((ty+1));$((tx+1))H\033[31mX\033[0m"; fi
                old_tx[i]=$tx; old_ty[i]=$ty
            else
                if (( state[i] == 0 )); then ((UIA++)); elif (( state[i] == 1 )); then ((UII++)); else ((UIX++)); fi
                if (( old_tx[i] != -1 )); then out+="\033[$((old_ty[i]+1));$((old_tx[i]+1))H "; old_tx[i]=-1; old_ty[i]=-1; fi
            fi
        fi
    done

    CONC_UP=$(echo "${CONCENTRATION}" | tr '[:lower:]' '[:upper:]');
    TRAP_STR=""; [[ $TRAP -eq 1 ]] && TRAP_STR=" \033[47;30m TRAP \033[0m"
    PILL_L="\033[47;30m PLAYERS ${PLAYERS} \033[0m \033[47;30m RANGE ${RANGE} \033[0m \033[47;30m INTERVAL ${INTERVAL} \033[0m \033[47;30m CONCENTRATION ${CONC_UP} \033[0m${TRAP_STR}"
    
    if [[ $TRAP -eq 1 ]]; then
        VIS=" PLAYERS: ${UIP}  ALIVE: ${UIA}  INFECTED: ${UII}  DEAD: ${UIX} "
        PILL_R="\033[46;30m PLAYERS: ${UIP} \033[0m\033[42;30m ALIVE: ${UIA} \033[0m\033[43;30m INFECTED: ${UII} \033[0m\033[41;30m DEAD: ${UIX} \033[0m"
    else
        VIS=" PLAYERS: ${UIP}  ALIVE: ${UIA}  INFECTED: ${UII}  DEAD: ${UIX}  ESCAPED: ${ESC} "
        PILL_R="\033[46;30m PLAYERS: ${UIP} \033[0m\033[42;30m ALIVE: ${UIA} \033[0m\033[43;30m INFECTED: ${UII} \033[0m\033[41;30m DEAD: ${UIX} \033[0m\033[44;30m ESCAPED: ${ESC} \033[0m"
    fi
    
    printf "%b" "${out}\033[${LINES};1H${PILL_L}\033[${LINES};$((COLS - ${#VIS} + 1))H${PILL_R}"
    [[ $GINF -eq 0 && $SPREAD -eq 1 ]] && break
    ((ticks++)); sleep 0.2
done
tput cnorm; echo -e "\n\nSimulation Ended."
