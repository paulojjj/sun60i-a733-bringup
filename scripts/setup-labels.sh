#!/usr/bin/env bash
# Cria os rótulos do projeto no GitHub. Rode uma vez: scripts/setup-labels.sh
set -euo pipefail
REPO=${REPO:-paulojjj/sun60i-a733-bringup}

L() { gh label create "$1" --repo "$REPO" --color "$2" --description "$3" --force; }

L "status:backlog"            "ededed" "Ainda não pronta para começar"
L "status:pronta"             "0e8a16" "Tem critério de aceite; dev pode começar"
L "status:em-desenvolvimento" "1d76db" "Dev trabalhando"
L "status:em-teste"           "5319e7" "Aguardando o lab"
L "status:em-revisao"         "fbca04" "Gerente revisando"
L "status:concluida"          "0e8a16" "Aprovada pelo gerente"
L "needs-human"               "d93f0b" "Gate ou decisão do humano"
L "teste:pedido"              "c5def5" "Dispara o lab neste PR"
L "teste-eth"                 "c5def5" "Inclui o teste de Ethernet"
L "tipo:bug"                  "b60205" "Falha"
L "tipo:decisao"              "d93f0b" "Pedido de decisão"
for m in M0 M1 M2 M3 M4 M5; do L "marco:$m" "bfdadc" "Marco $m"; done
for p in coordenador gerente kernel-dev lab pesquisador upstream humano; do L "papel:$p" "f9d0c4" "Responsável: $p"; done
for n in 1 2 3; do L "rejeicoes:$n" "e99695" "Rejeições do gerente: $n"; done
