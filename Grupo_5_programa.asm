
# Sistema de Monitorizacao e Analise de Dados (Assembly MIPS - MARS 32 bits)

# Convencao de registos persistentes:
#   $t0 = Temperatura do Porto  (0..40)
#   $t1 = Temperatura de Lisboa (0..40)
#   $t2 = Temperatura de Faro   (0..40)
#   $t3 = Temperatura de Chaves (0..40)
#   $t4 = Estado de dados validos (0 = sem dados, 1 = dados registados)
# Registos temporarios: $t5 - $t9 | Syscalls/args: $a0, $v0


.data
    # --- Menu e mensagens gerais ---
    str_menu:         .asciiz "\n---------------- MENU PRINCIPAL ----------------\n1 - Registar ou substituir as quatro temperaturas\n2 - Apresentar resumo estatistico e classificacao\n3 - Apresentar histograma textual\n4 - Codificar e descodificar as temperaturas (32 bits)\n5 - Analisar alertas para um limiar indicado pelo utilizador\n0 - Terminar o programa\n------------------------------------------------\nEscolha uma opcao: "
    str_op_inv:       .asciiz "\n[Erro] Opcao desconhecida. Tenta novamente.\n"
    str_sem_dados:    .asciiz "\nAinda nao existem dados registados.\n"
    str_fim:          .asciiz "\nPrograma terminado. Obrigado!\n"

    # --- Nomes fixos das cidades ---
    str_porto:        .asciiz "Porto"
    str_lisboa:       .asciiz "Lisboa"
    str_faro:         .asciiz "Faro"
    str_chaves:       .asciiz "Chaves"

    # --- Modulo 1: Registo ---
    str_reg_titulo:   .asciiz "\n--- Registo de Temperaturas (0 a 40 C) ---\n"
    str_ask_porto:    .asciiz "Temperatura do Porto: "
    str_ask_lisboa:   .asciiz "Temperatura de Lisboa: "
    str_ask_faro:     .asciiz "Temperatura de Faro: "
    str_ask_chaves:   .asciiz "Temperatura de Chaves: "
    str_temp_inv:     .asciiz "[Erro] Valor fora de [0, 40]. Operacao anulada; dados anteriores mantidos.\n"
    str_reg_ok:       .asciiz "Temperaturas registadas com sucesso!\n"

    # --- Modulo 2: Estatisticas ---
    str_est_titulo:   .asciiz "\n--- Resumo Estatistico e Classificacao ---\n"
    str_dois_pontos:  .asciiz ": "
    str_graus_sep:    .asciiz " C - "
    str_frio:         .asciiz "Frio"
    str_ameno:        .asciiz "Ameno"
    str_quente:       .asciiz "Quente"
    str_min:          .asciiz "Temperatura minima: "
    str_max:          .asciiz "Temperatura maxima: "
    str_abre_par:     .asciiz " C ("
    str_fecha_par:    .asciiz ")\n"
    str_soma:         .asciiz "Soma das temperaturas: "
    str_media:        .asciiz "Media inteira (soma >> 2): "
    str_graus:        .asciiz " C\n"

    # --- Modulo 3: Histograma ---
    str_hist_titulo:  .asciiz "\n--- Histograma Textual (cada * = 2 C) ---\n"
    str_hist_sep:     .asciiz " - "
    str_ast:          .asciiz "*"

    # --- Modulo 4: Codificacao / Descodificacao ---
    str_cod_titulo:   .asciiz "\n--- Codificacao Compacta (32 bits) ---\n"
    str_hex_lbl:      .asciiz "Palavra W (Hex): 0x"
    str_bin_lbl:      .asciiz "Palavra W (Bin): "
    str_desc_titulo:  .asciiz "Valores descodificados de W:\n"
    str_match_ok:     .asciiz "Verificacao: Os valores descodificados coincidem com os originais.\n"
    str_match_err:    .asciiz "Verificacao: ERRO - Os valores nao coincidem!\n"
    str_hex_a:        .asciiz "A"
    str_hex_b:        .asciiz "B"
    str_hex_c:        .asciiz "C"
    str_hex_d:        .asciiz "D"
    str_hex_e:        .asciiz "E"
    str_hex_f:        .asciiz "F"

    # --- Modulo 5: Alertas ---
    str_al_titulo:    .asciiz "\n--- Analise de Alertas ---\n"
    str_ask_limiar:   .asciiz "Introduza o limiar L (0 a 40): "
    str_limiar_inv:   .asciiz "[Erro] Limiar fora de [0, 40]. Operacao rejeitada.\n"
    str_mask_lbl:     .asciiz "Mascara de alertas (Porto..Chaves): "
    str_cid_alerta:   .asciiz "Cidades com alerta: "
    str_nenhuma:      .asciiz "Nenhuma\n"
    str_virgula:      .asciiz ", "
    str_tot_alertas:  .asciiz "Total de alertas ativos: "

    str_espaco:       .asciiz " "
    nl:               .asciiz "\n"

.text
.globl main


# INICIALIZACAO

main:
    li   $t0, 0               # Porto = 0
    li   $t1, 0               # Lisboa = 0
    li   $t2, 0               # Faro = 0
    li   $t3, 0               # Chaves = 0
    li   $t4, 0               # Flag: 0 = ainda nao existem dados validos


# M1 MENU PRINCIPAL E GESTAO DE ESTADO

menu:
    la   $a0, str_menu
    li   $v0, 4
    syscall

    li   $v0, 5               # read_int -> opcao
    syscall
    move $t5, $v0

    beq  $t5, 0, fim
    beq  $t5, 1, registo
    beq  $t5, 2, menu_chk_est
    beq  $t5, 3, menu_chk_hist
    beq  $t5, 4, menu_chk_cod
    beq  $t5, 5, menu_chk_alert

    # Opcao desconhecida
    la   $a0, str_op_inv
    li   $v0, 4
    syscall
    j    menu

menu_chk_est:
    beq  $t4, $zero, menu_sem_dados
    j    estatisticas

menu_chk_hist:
    beq  $t4, $zero, menu_sem_dados
    j    histograma

menu_chk_cod:
    beq  $t4, $zero, menu_sem_dados
    j    codificacao

menu_chk_alert:
    beq  $t4, $zero, menu_sem_dados
    j    alertas

menu_sem_dados:
    la   $a0, str_sem_dados
    li   $v0, 4
    syscall
    j    menu


# M1 - REGISTO TRANSACIONAL DAS QUATRO TEMPERATURAS

registo:
    la   $a0, str_reg_titulo
    li   $v0, 4
    syscall

    li   $t9, 1               # Flag de validade: 1 = tudo ok, 0 = houve erro

    # Porto -> $t5
    la   $a0, str_ask_porto
    li   $v0, 4
    syscall
    li   $v0, 5
    syscall
    move $t5, $v0
    bltz $t5, reg_err_p
    ble  $t5, 40, reg_read_lx
reg_err_p:
    li   $t9, 0

reg_read_lx:
    # Lisboa -> $t6
    la   $a0, str_ask_lisboa
    li   $v0, 4
    syscall
    li   $v0, 5
    syscall
    move $t6, $v0
    bltz $t6, reg_err_l
    ble  $t6, 40, reg_read_faro
reg_err_l:
    li   $t9, 0

reg_read_faro:
    # Faro -> $t7
    la   $a0, str_ask_faro
    li   $v0, 4
    syscall
    li   $v0, 5
    syscall
    move $t7, $v0
    bltz $t7, reg_err_f
    ble  $t7, 40, reg_read_chaves
reg_err_f:
    li   $t9, 0

reg_read_chaves:
    # Chaves -> $t8
    la   $a0, str_ask_chaves
    li   $v0, 4
    syscall
    li   $v0, 5
    syscall
    move $t8, $v0
    bltz $t8, reg_err_c
    ble  $t8, 40, reg_validar
reg_err_c:
    li   $t9, 0

reg_validar:
    beq  $t9, $zero, reg_invalido

    # Todas validas: commit nos registos persistentes
    move $t0, $t5
    move $t1, $t6
    move $t2, $t7
    move $t3, $t8
    li   $t4, 1

    la   $a0, str_reg_ok
    li   $v0, 4
    syscall
    j    menu

reg_invalido:
    la   $a0, str_temp_inv
    li   $v0, 4
    syscall
    j    menu


# M2 - RESUMO ESTATISTICO E CLASSIFICACAO

estatisticas:
    la   $a0, str_est_titulo
    li   $v0, 4
    syscall

    # Ciclo pelas 4 cidades (0=Porto, 1=Lisboa, 2=Faro, 3=Chaves) para listar e classificar
    li   $t8, 0
est_loop:
    bge  $t8, 4, est_calc_minmax

    beq  $t8, 0, est_sel_porto
    beq  $t8, 1, est_sel_lisboa
    beq  $t8, 2, est_sel_faro
    la   $a0, str_chaves
    move $t5, $t3
    j    est_print_linha

est_sel_porto:
    la   $a0, str_porto
    move $t5, $t0
    j    est_print_linha

est_sel_lisboa:
    la   $a0, str_lisboa
    move $t5, $t1
    j    est_print_linha

est_sel_faro:
    la   $a0, str_faro
    move $t5, $t2

est_print_linha:
    li   $v0, 4               # Nome da cidade
    syscall

    la   $a0, str_dois_pontos
    li   $v0, 4
    syscall

    move $a0, $t5             # Valor da temperatura
    li   $v0, 1
    syscall

    la   $a0, str_graus_sep
    li   $v0, 4
    syscall

    # Classificacao: 0-9 Frio | 10-24 Ameno | 25-40 Quente
    blt  $t5, 10, est_frio
    blt  $t5, 25, est_ameno
    la   $a0, str_quente
    j    est_print_class

est_frio:
    la   $a0, str_frio
    j    est_print_class

est_ameno:
    la   $a0, str_ameno

est_print_class:
    li   $v0, 4
    syscall

    la   $a0, nl
    li   $v0, 4
    syscall

    addi $t8, $t8, 1
    j    est_loop

est_calc_minmax:
    # --- Minimo (em empate prevalece a primeira cidade -> usa comparacao estrita <) ---
    move $t5, $t0             # $t5 = min_val (inicializa com Porto)
    li   $t6, 0               # $t6 = id da cidade (0=Porto, 1=Lisboa, 2=Faro, 3=Chaves)

    bge  $t1, $t5, est_min_faro
    move $t5, $t1
    li   $t6, 1

est_min_faro:
    bge  $t2, $t5, est_min_chaves
    move $t5, $t2
    li   $t6, 2

est_min_chaves:
    bge  $t3, $t5, est_print_min
    move $t5, $t3
    li   $t6, 3

est_print_min:
    la   $a0, str_min
    li   $v0, 4
    syscall
    move $a0, $t5
    li   $v0, 1
    syscall
    la   $a0, str_abre_par
    li   $v0, 4
    syscall

    beq  $t6, 0, est_min_n0
    beq  $t6, 1, est_min_n1
    beq  $t6, 2, est_min_n2
    la   $a0, str_chaves
    j    est_min_nfim
est_min_n0:
    la   $a0, str_porto
    j    est_min_nfim
est_min_n1:
    la   $a0, str_lisboa
    j    est_min_nfim
est_min_n2:
    la   $a0, str_faro
est_min_nfim:
    li   $v0, 4
    syscall
    la   $a0, str_fecha_par
    li   $v0, 4
    syscall

    # --- Maximo (em empate prevalece a primeira cidade -> usa comparacao estrita >) ---
    move $t5, $t0             # $t5 = max_val (inicializa com Porto)
    li   $t6, 0               # $t6 = id da cidade

    ble  $t1, $t5, est_max_faro
    move $t5, $t1
    li   $t6, 1

est_max_faro:
    ble  $t2, $t5, est_max_chaves
    move $t5, $t2
    li   $t6, 2

est_max_chaves:
    ble  $t3, $t5, est_print_max
    move $t5, $t3
    li   $t6, 3

est_print_max:
    la   $a0, str_max
    li   $v0, 4
    syscall
    move $a0, $t5
    li   $v0, 1
    syscall
    la   $a0, str_abre_par
    li   $v0, 4
    syscall

    beq  $t6, 0, est_max_n0
    beq  $t6, 1, est_max_n1
    beq  $t6, 2, est_max_n2
    la   $a0, str_chaves
    j    est_max_nfim
est_max_n0:
    la   $a0, str_porto
    j    est_max_nfim
est_max_n1:
    la   $a0, str_lisboa
    j    est_max_nfim
est_max_n2:
    la   $a0, str_faro
est_max_nfim:
    li   $v0, 4
    syscall
    la   $a0, str_fecha_par
    li   $v0, 4
    syscall

    # --- Soma e Media Inteira por Defeito (soma >> 2) ---
    add  $t5, $t0, $t1
    add  $t5, $t5, $t2
    add  $t5, $t5, $t3        # $t5 = soma
    srl  $t6, $t5, 2          # $t6 = soma >> 2 (divisao inteira por 4)

    la   $a0, str_soma
    li   $v0, 4
    syscall
    move $a0, $t5
    li   $v0, 1
    syscall
    la   $a0, nl
    li   $v0, 4
    syscall

    la   $a0, str_media
    li   $v0, 4
    syscall
    move $a0, $t6
    li   $v0, 1
    syscall
    la   $a0, str_graus
    li   $v0, 4
    syscall

    j    menu


# M3 - HISTOGRAMA TEXTUAL (cada '*' = 2 C -> temperatura >> 1)

histograma:
    la   $a0, str_hist_titulo
    li   $v0, 4
    syscall

    li   $t8, 0               # Indice da cidade (0..3)
hist_loop:
    bge  $t8, 4, menu

    beq  $t8, 0, hist_c0
    beq  $t8, 1, hist_c1
    beq  $t8, 2, hist_c2
    la   $a0, str_chaves
    move $t5, $t3
    j    hist_draw

hist_c0:
    la   $a0, str_porto
    move $t5, $t0
    j    hist_draw

hist_c1:
    la   $a0, str_lisboa
    move $t5, $t1
    j    hist_draw

hist_c2:
    la   $a0, str_faro
    move $t5, $t2

hist_draw:
    li   $v0, 4               # Nome da cidade
    syscall

    la   $a0, str_hist_sep    # " - "
    li   $v0, 4
    syscall

    move $a0, $t5             # Valor numerico
    li   $v0, 1
    syscall

    # Calcular comprimento da barra = temperatura >> 1
    srl  $t6, $t5, 1
    blez $t6, hist_ast_done   # Barra vazia (0 ou 1 C): nao imprimir espaco extra

    la   $a0, str_espaco      # Separador ' ' antes dos asteriscos
    li   $v0, 4
    syscall

hist_ast_loop:
    blez $t6, hist_ast_done
    la   $a0, str_ast
    li   $v0, 4
    syscall
    addi $t6, $t6, -1
    j    hist_ast_loop

hist_ast_done:
    la   $a0, nl
    li   $v0, 4
    syscall

    addi $t8, $t8, 1
    j    hist_loop


# M4 - CODIFICACAO E DESCODIFICACAO EM 32 BITS

codificacao:
    la   $a0, str_cod_titulo
    li   $v0, 4
    syscall

    # Empacotar: W = (Porto << 24) | (Lisboa << 16) | (Faro << 8) | Chaves
    sll  $t5, $t0, 24
    sll  $t6, $t1, 16
    or   $t5, $t5, $t6
    sll  $t6, $t2, 8
    or   $t5, $t5, $t6
    or   $t5, $t5, $t3        # $t5 guarda a palavra W de 32 bits

    # --- Imprimir W em Hexadecimal (8 nibbles com deslocamento fixo) ---
    la   $a0, str_hex_lbl
    li   $v0, 4
    syscall

    move $t7, $t5             # Copia de W para ir deslocando a esquerda
    li   $t6, 8               # 8 nibbles por imprimir
cod_hex_loop:
    blez $t6, cod_hex_done
    srl  $t8, $t7, 28         # Isolar nibble mais significativo (bits 31..28)
    blt  $t8, 10, cod_hex_num
    beq  $t8, 10, cod_hex_a
    beq  $t8, 11, cod_hex_b
    beq  $t8, 12, cod_hex_c
    beq  $t8, 13, cod_hex_d
    beq  $t8, 14, cod_hex_e
    la   $a0, str_hex_f
    j    cod_hex_str
cod_hex_a:
    la   $a0, str_hex_a
    j    cod_hex_str
cod_hex_b:
    la   $a0, str_hex_b
    j    cod_hex_str
cod_hex_c:
    la   $a0, str_hex_c
    j    cod_hex_str
cod_hex_d:
    la   $a0, str_hex_d
    j    cod_hex_str
cod_hex_e:
    la   $a0, str_hex_e
cod_hex_str:
    li   $v0, 4
    syscall
    j    cod_hex_next
cod_hex_num:
    move $a0, $t8
    li   $v0, 1               # Imprimir digito 0..9
    syscall
cod_hex_next:
    sll  $t7, $t7, 4          # Avancar para o proximo nibble
    addi $t6, $t6, -1
    j    cod_hex_loop

cod_hex_done:
    la   $a0, nl
    li   $v0, 4
    syscall

    # --- Imprimir W em Binario (32 bits, grupos de 8 bits) sem syscall 35 ---
    la   $a0, str_bin_lbl
    li   $v0, 4
    syscall

    move $t8, $t5             # Copia de W para ir deslocando bit a bit
    li   $t6, 32              # 32 bits por imprimir
    li   $t7, 0               # Contador dentro do grupo de 8 bits
cod_bin_loop:
    blez $t6, cod_bin_done
    srl  $t9, $t8, 31         # Extrair bit mais significativo (0 ou 1)
    move $a0, $t9
    li   $v0, 1               # Imprimir 0 ou 1
    syscall

    sll  $t8, $t8, 1          # Avancar para o proximo bit
    addi $t7, $t7, 1
    addi $t6, $t6, -1
    blez $t6, cod_bin_done    # Nao imprimir espaco a seguir ao ultimo bit
    bne  $t7, 8, cod_bin_loop

    la   $a0, str_espaco      # Separador ' ' entre bytes
    li   $v0, 4
    syscall
    li   $t7, 0
    j    cod_bin_loop

cod_bin_done:
    la   $a0, nl
    li   $v0, 4
    syscall

    # --- Descodificar W com deslocamentos e mascaras + verificar igualdade ---
    la   $a0, str_desc_titulo
    li   $v0, 4
    syscall

    li   $t9, 1               # Flag de coincidencia (1 = tudo igual, 0 = erro)

    # Porto (bits 31..24)
    srl  $t6, $t5, 24
    andi $t6, $t6, 0xFF
    la   $a0, str_porto
    li   $v0, 4
    syscall
    la   $a0, str_dois_pontos
    li   $v0, 4
    syscall
    move $a0, $t6
    li   $v0, 1
    syscall
    la   $a0, str_graus
    li   $v0, 4
    syscall
    beq  $t6, $t0, cod_dec_lx
    li   $t9, 0

cod_dec_lx:
    # Lisboa (bits 23..16)
    srl  $t6, $t5, 16
    andi $t6, $t6, 0xFF
    la   $a0, str_lisboa
    li   $v0, 4
    syscall
    la   $a0, str_dois_pontos
    li   $v0, 4
    syscall
    move $a0, $t6
    li   $v0, 1
    syscall
    la   $a0, str_graus
    li   $v0, 4
    syscall
    beq  $t6, $t1, cod_dec_faro
    li   $t9, 0

cod_dec_faro:
    # Faro (bits 15..8)
    srl  $t6, $t5, 8
    andi $t6, $t6, 0xFF
    la   $a0, str_faro
    li   $v0, 4
    syscall
    la   $a0, str_dois_pontos
    li   $v0, 4
    syscall
    move $a0, $t6
    li   $v0, 1
    syscall
    la   $a0, str_graus
    li   $v0, 4
    syscall
    beq  $t6, $t2, cod_dec_chaves
    li   $t9, 0

cod_dec_chaves:
    # Chaves (bits 7..0)
    andi $t6, $t5, 0xFF
    la   $a0, str_chaves
    li   $v0, 4
    syscall
    la   $a0, str_dois_pontos
    li   $v0, 4
    syscall
    move $a0, $t6
    li   $v0, 1
    syscall
    la   $a0, str_graus
    li   $v0, 4
    syscall
    beq  $t6, $t3, cod_check_match
    li   $t9, 0

cod_check_match:
    beq  $t9, $zero, cod_mismatch
    la   $a0, str_match_ok
    li   $v0, 4
    syscall
    j    menu

cod_mismatch:
    la   $a0, str_match_err
    li   $v0, 4
    syscall
    j    menu


# M5 - ALERTAS CONFIGURAVEIS (mascara de 4 bits: bit 3=Porto .. bit 0=Chaves)

    la   $a0, str_al_titulo
    li   $v0, 4
    syscall

    la   $a0, str_ask_limiar
    li   $v0, 4
    syscall
    li   $v0, 5               # read_int -> limiar L
    syscall
    move $t5, $v0

    # Validar L em [0, 40]
    bltz $t5, al_invalido
    bgt  $t5, 40, al_invalido

    # Construir mascara de 4 bits em $t6 (alerta ativo se temp >= L)
    li   $t6, 0

    blt  $t0, $t5, al_chk_lx
    ori  $t6, $t6, 8          # Bit 3 = Porto (1000)
al_chk_lx:
    blt  $t1, $t5, al_chk_faro
    ori  $t6, $t6, 4          # Bit 2 = Lisboa (0100)
al_chk_faro:
    blt  $t2, $t5, al_chk_chaves
    ori  $t6, $t6, 2          # Bit 1 = Faro (0010)
al_chk_chaves:
    blt  $t3, $t5, al_print_mask
    ori  $t6, $t6, 1          # Bit 0 = Chaves (0001)

al_print_mask:
    la   $a0, str_mask_lbl
    li   $v0, 4
    syscall

    # Imprimir mascara em binario (4 digitos) e contar bits ativos no ciclo
    li   $t7, 0               # $t7 = total de alertas ativos
    sll  $t8, $t6, 28         # Alinhar os 4 bits (3..0) com os bits 31..28
    li   $t5, 4               # Contador de bits (4..1)
al_mask_loop:
    blez $t5, al_mask_done
    srl  $t9, $t8, 31         # Extrair bit mais significativo (0 ou 1)
    add  $t7, $t7, $t9        # Acumular contagem de alertas
    move $a0, $t9
    li   $v0, 1               # Imprimir 0 ou 1
    syscall
    sll  $t8, $t8, 1          # Avancar para o proximo bit
    addi $t5, $t5, -1
    j    al_mask_loop

al_mask_done:
    la   $a0, nl
    li   $v0, 4
    syscall

    # Listar cidades em alerta
    la   $a0, str_cid_alerta
    li   $v0, 4
    syscall

    beq  $t7, $zero, al_sem_alertas
    li   $t8, 0               # Flag para controlar a virgula entre cidades

    # Porto (bit 3)
    andi $t9, $t6, 8
    beq  $t9, $zero, al_list_lx
    la   $a0, str_porto
    li   $v0, 4
    syscall
    li   $t8, 1

al_list_lx:
    # Lisboa (bit 2)
    andi $t9, $t6, 4
    beq  $t9, $zero, al_list_faro
    beq  $t8, $zero, al_lx_no_comma
    la   $a0, str_virgula
    li   $v0, 4
    syscall
al_lx_no_comma:
    la   $a0, str_lisboa
    li   $v0, 4
    syscall
    li   $t8, 1

al_list_faro:
    # Faro (bit 1)
    andi $t9, $t6, 2
    beq  $t9, $zero, al_list_chaves
    beq  $t8, $zero, al_faro_no_comma
    la   $a0, str_virgula
    li   $v0, 4
    syscall
al_faro_no_comma:
    la   $a0, str_faro
    li   $v0, 4
    syscall
    li   $t8, 1

al_list_chaves:
    # Chaves (bit 0)
    andi $t9, $t6, 1
    beq  $t9, $zero, al_list_done
    beq  $t8, $zero, al_chaves_no_comma
    la   $a0, str_virgula
    li   $v0, 4
    syscall
al_chaves_no_comma:
    la   $a0, str_chaves
    li   $v0, 4
    syscall

al_list_done:
    la   $a0, nl
    li   $v0, 4
    syscall
    j    al_print_total

al_sem_alertas:
    la   $a0, str_nenhuma
    li   $v0, 4
    syscall

al_print_total:
    la   $a0, str_tot_alertas
    li   $v0, 4
    syscall
    move $a0, $t7
    li   $v0, 1
    syscall
    la   $a0, nl
    li   $v0, 4
    syscall
    j    menu

al_invalido:
    la   $a0, str_limiar_inv
    li   $v0, 4
    syscall
    j    menu


# TERMINAR PROGRAMA

fim:
    la   $a0, str_fim
    li   $v0, 4
    syscall

    li   $v0, 10              # Syscall exit do MARS
    syscall
