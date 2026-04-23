#!/bin/bash

# Arquivo para salvar os equipamentos (formato: NOME|IP)
CONFIG_FILE="$HOME/pingador/equipamentos.txt"

# Cores
VERDE='\033[0;32m'
VERMELHO='\033[0;31m'
AMARELO='\033[1;33m'
AZUL='\033[0;34m'
ROXO='\033[0;35m'
CIANO='\033[0;36m'
BRANCO='\033[1;37m'
NC='\033[0m' # Sem cor
BOLD='\033[1m'

# Criar arquivo se não existir
mkdir -p "$HOME/pingador"
touch "$CONFIG_FILE"

# Função para exibir o logo
mostrar_logo() {
    clear
    echo -e "${CIANO}"
    echo "░▒▓███████▓▒░░▒▓█▓▒░▒▓███████▓▒░ ░▒▓██████▓▒░ ░▒▓██████▓▒░░▒▓███████▓▒░ ░▒▓██████▓▒░░▒▓███████▓▒░"
    echo "░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░"
    echo "░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░      ░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░"
    echo "░▒▓███████▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒▒▓███▓▒░▒▓████████▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓███████▓▒░"
    echo "░▒▓█▓▒░      ░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░"
    echo "░▒▓█▓▒░      ░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░"
    echo "░▒▓█▓▒░      ░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░░▒▓██████▓▒░░▒▓█▓▒░░▒▓█▓▒░▒▓███████▓▒░ ░▒▓██████▓▒░░▒▓█▓▒░░▒▓█▓▒░"
    echo -e "${NC}"
    echo -e "${VERDE}PINGADOR DE REDE - Monitoramento em Tempo Real${NC}"
    echo -e "${AZUL}════════════════════════════════════════════════════════════════════════════════${NC}"
    echo ""
}

# Função para barra de loading
barra_loading() {
    local segundos=$1
    local caracteres=40
    local intervalo=$(echo "scale=2; $segundos / $caracteres" | bc)
    
    for i in $(seq 1 $caracteres); do
        percentual=$(echo "scale=0; $i * 100 / $caracteres" | bc)
        
        # Verificar se alguma tecla foi pressionada
        if read -t $intervalo -n 1 tecla; then
            case $tecla in
                m|M) return 1 ;;
                q|Q) echo ""; exit 0 ;;
            esac
        fi
        
        echo -ne "${AMARELO}["
        for j in $(seq 1 $i); do
            echo -ne "▓"
        done
        for j in $(seq $(($i + 1)) $caracteres); do
            echo -ne "░"
        done
        echo -ne "] ${percentual}%   \r"
    done
    echo -ne "\n"
    return 0
}

# Função para adicionar equipamento
adicionar() {
    clear
    mostrar_logo
    echo -e "${BOLD}${VERDE}ADICIONAR EQUIPAMENTO${NC}"
    echo ""
    read -p "Nome/Descrição: " nome
    read -p "IP ou Hostname: " ip
    
    if [ -z "$ip" ]; then
        echo -e "\n${VERMELHO}ERRO: IP/Hostname é obrigatório!${NC}"
        sleep 2
        return
    fi
    
    if [ -z "$nome" ]; then
        nome="$ip"
    fi
    
    # Verificar se já existe
    if grep -q "|$ip$" "$CONFIG_FILE"; then
        echo -e "\n${VERMELHO}ERRO: IP $ip já está cadastrado!${NC}"
        sleep 2
        return
    fi
    
    echo "$nome|$ip" >> "$CONFIG_FILE"
    echo -e "\n${VERDE}Equipamento \"$nome\" ($ip) adicionado com sucesso!${NC}"
    sleep 2
}

# Função para listar equipamentos
listar() {
    clear
    mostrar_logo
    echo -e "${BOLD}${CIANO}EQUIPAMENTOS CADASTRADOS${NC}"
    echo ""
    
    if [ ! -s "$CONFIG_FILE" ]; then
        echo -e "${AMARELO}Nenhum equipamento cadastrado ainda...${NC}"
        echo -e "${AMARELO}Use a opção [1] para adicionar.${NC}"
    else
        echo -e "${AZUL}┌────┬──────────────────────────────────────┬──────────────────┐${NC}"
        echo -e "${AZUL}│ #  │ NOME                                 │ IP               │${NC}"
        echo -e "${AZUL}├────┼──────────────────────────────────────┼──────────────────┤${NC}"
        
        local count=0
        while IFS='|' read -r nome ip; do
            count=$((count + 1))
            printf "${AZUL}│${NC} %-2d ${AZUL}│${NC} %-36s ${AZUL}│${NC} %-16s ${AZUL}│${NC}\n" "$count" "${nome:0:36}" "$ip"
        done < "$CONFIG_FILE"
        
        echo -e "${AZUL}└────┴──────────────────────────────────────┴──────────────────┘${NC}"
        echo ""
        echo -e "${VERDE}Total: $count equipamento(s) cadastrado(s)${NC}"
    fi
    
    echo ""
    read -p "Pressione Enter para continuar..."
}

# Função para remover equipamento
remover() {
    clear
    mostrar_logo
    echo -e "${BOLD}${VERMELHO}REMOVER EQUIPAMENTO${NC}"
    echo ""
    
    if [ ! -s "$CONFIG_FILE" ]; then
        echo -e "${AMARELO}Nenhum equipamento cadastrado!${NC}"
        sleep 2
        return
    fi
    
    echo -e "${AZUL}┌────┬──────────────────────────────────────┬──────────────────┐${NC}"
    echo -e "${AZUL}│ #  │ NOME                                 │ IP               │${NC}"
    echo -e "${AZUL}├────┼──────────────────────────────────────┼──────────────────┤${NC}"
    
    local count=0
    while IFS='|' read -r nome ip; do
        count=$((count + 1))
        printf "${AZUL}│${NC} %-2d ${AZUL}│${NC} %-36s ${AZUL}│${NC} %-16s ${AZUL}│${NC}\n" "$count" "${nome:0:36}" "$ip"
    done < "$CONFIG_FILE"
    
    echo -e "${AZUL}└────┴──────────────────────────────────────┴──────────────────┘${NC}"
    echo ""
    read -p "Número para remover: " num
    
    if [[ "$num" =~ ^[0-9]+$ ]] && [ "$num" -le "$count" ] && [ "$num" -gt 0 ]; then
        linha_removida=$(sed -n "${num}p" "$CONFIG_FILE")
        nome_removido=$(echo "$linha_removida" | cut -d'|' -f1)
        
        sed -i "${num}d" "$CONFIG_FILE"
        echo -e "\n${VERDE}Equipamento \"$nome_removido\" removido!${NC}"
    else
        echo -e "\n${VERMELHO}Número inválido!${NC}"
    fi
    sleep 2
}

# Função de monitoramento
monitorar() {
    while true; do
        clear
        mostrar_logo
        
        if [ ! -s "$CONFIG_FILE" ]; then
            echo -e "${AMARELO}Nenhum equipamento cadastrado!${NC}"
            echo -e "Voltando ao menu..."
            sleep 2
            return
        fi
        
        echo -e "${BOLD}${VERDE}MONITORANDO EQUIPAMENTOS...${NC}\n"
        
        local ONLINE=0
        local TOTAL=0
        
        while IFS='|' read -r nome ip; do
            TOTAL=$((TOTAL + 1))
            if ping -c 1 -W 2 "$ip" &> /dev/null; then
                echo -e "${VERDE}[ONLINE]${NC}  - $nome ($ip)"
                ONLINE=$((ONLINE + 1))
            else
                echo -e "${VERMELHO}[OFFLINE]${NC} - $nome ($ip)"
            fi
        done < "$CONFIG_FILE"
        
        echo ""
        echo -e "${AZUL}════════════════════════════════════════════════════════════════${NC}"
        echo -e "${BOLD}RESUMO: ${VERDE}$ONLINE/${TOTAL} online${NC} | ${VERMELHO}$((TOTAL - ONLINE))/${TOTAL} offline${NC}"
        echo -e "${AZUL}════════════════════════════════════════════════════════════════${NC}"
        echo ""
        echo -e "${AMARELO}Próxima verificação em 10 segundos...${NC}"
        echo -e "${VERDE}Pressione [M] para Menu | [Q] para Sair${NC}"
        echo ""
        
        # Barra de loading
        barra_loading 10
        local result=$?
        if [ $result -eq 1 ]; then
            echo -e "\n${AMARELO}Voltando ao menu...${NC}"
            sleep 1
            return
        fi
    done
}

# Menu principal
while true; do
    clear
    mostrar_logo
    
    echo -e "${BOLD}${AZUL}╔════════════════════════════════════════════════════════╗${NC}"
    echo -e "${BOLD}${AZUL}║                      MENU PRINCIPAL                    ║${NC}"
    echo -e "${BOLD}${AZUL}╚════════════════════════════════════════════════════════╝${NC}"
    echo ""
    echo -e "${VERDE}  1 - Iniciar Monitoramento${NC}"
    echo -e "${AZUL}  2 - Adicionar Equipamento${NC}"
    echo -e "${CIANO}  3 - Listar Equipamentos${NC}"
    echo -e "${VERMELHO}  4 - Remover Equipamento${NC}"
    echo -e "${ROXO}  5 - Sair${NC}"
    echo ""
    echo -e "${AMARELO}Configuração: ${CIANO}$CONFIG_FILE${NC}"
    echo ""
    read -p "ESCOLHA UMA OPÇÃO: " opcao
    
    case $opcao in
        1) monitorar ;;
        2) adicionar ;;
        3) listar ;;
        4) remover ;;
        5) 
            clear
            echo -e "${VERDE}"
            echo "░▒▓███████▓▒░░▒▓█▓▒░▒▓███████▓▒░ ░▒▓██████▓▒░ ░▒▓██████▓▒░░▒▓███████▓▒░ ░▒▓██████▓▒░░▒▓███████▓▒░"
            echo "░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░"
            echo "░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░      ░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░"
            echo "░▒▓███████▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒▒▓███▓▒░▒▓████████▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓███████▓▒░"
            echo "░▒▓█▓▒░      ░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░"
            echo "░▒▓█▓▒░      ░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░"
            echo "░▒▓█▓▒░      ░▒▓█▓▒░▒▓█▓▒░░▒▓█▓▒░░▒▓██████▓▒░░▒▓█▓▒░░▒▓█▓▒░▒▓███████▓▒░ ░▒▓██████▓▒░░▒▓█▓▒░░▒▓█▓▒░"
            echo -e "${NC}"
            echo -e "\n${VERDE}Sistema encerrado.${NC}"
            echo ""
            exit 0
            ;;
        *)
            echo -e "\n${VERMELHO}Opção inválida!${NC}"
            sleep 1
            ;;
    esac
done