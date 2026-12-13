# ==============================================================================
# GUIA DE ESTUDO PARA DEFESA ORAL - ARQUITETURA E ORGANIZACAO DE COMPUTADORES
# Ficheiro : Grupo_5_programa_comentado.asm (copia integralmente comentada)
# Simulador: MARS 4.5 (Assembly MIPS - 32 bits)
# ==============================================================================
#
# RESUMO DA ARQUITETURA DE REGISTOS (MUITO PERGUNTADO NA DEFESA!):
# No hardware MIPS real, todos os registos $t0 a $t9 sao temporarios. Contudo,
# neste projeto definimos uma CONVENCAO DE SOFTWARE que divide $t0-$t9 em dois
# grupos com papeis estritamente separados:
#
#   1) REGISTOS PERSISTENTES ($t0 a $t4) -> "Base de Dados" em CPU:
#      - $t0 : Temperatura atual do Porto  (inteiro valido entre 0 e 40 C)
#      - $t1 : Temperatura atual de Lisboa (inteiro valido entre 0 e 40 C)
#      - $t2 : Temperatura atual de Faro   (inteiro valido entre 0 e 40 C)
#      - $t3 : Temperatura atual de Chaves (inteiro valido entre 0 e 40 C)
#      - $t4 : Flag booleana de estado (0 = sem dados registados; 1 = dados ok)
#      REGRA DE OURO: Nenhum modulo (M2, M3, M4, M5 ou Menu) pode escrever em
#      $t0-$t4! So `main` (inicializacao a 0) e `reg_validar` (apos validar as
#      4 entradas) alteram $t0-$t4. Assim, os dados sobrevivem entre operacoes.
#
#   2) REGISTOS TEMPORARIOS / RASCUNHO ($t5 a $t9):
#      - Usados livremente dentro de cada modulo para contadores de ciclos,
#        acumuladores, mascaras de bits, copias de trabalho e flags locais.
#      - Podem ser esmagados sem problema ao mudar de modulo.
#
#   3) REGISTOS DE INTERFACE COM O SISTEMA ($a0 e $v0):
#      - $v0 : Codigo do servico da syscall ANTES de `syscall`; no caso da
#              syscall 5 (read_int), $v0 recebe tambem o inteiro lido do teclado!
#      - $a0 : Argumento enviado para a syscall (endereco da string na syscall 4,
#              ou valor inteiro a imprimir na syscall 1).
#
# TABELA RAPIDA DAS 4 SYSCALLS USADAS NO PROGRAMA:
#   - $v0 = 1  -> print_int    : imprime no ecra o inteiro guardado em $a0
#   - $v0 = 4  -> print_string : imprime a string cujo endereco esta em $a0 (ate '\0')
#   - $v0 = 5  -> read_int     : le um inteiro do teclado e devolve-o em $v0
#   - $v0 = 10 -> exit         : termina a execucao do programa no MARS
# ==============================================================================


# ==============================================================================
# SECCAO .data (SEGMENTO DE DADOS EM MEMORIA RAM - A PARTIR DE 0x10010000)
# ==============================================================================
# O que faz `.data`?
#   Indica ao assemblador do MARS que as linhas seguintes reservam memoria RAM
#   estatica para constantes/strings, em vez de instrucoes do processador.
#
# O que faz `.asciiz`?
#   Guarda cada caracter da string em bytes consecutivos (codigo ASCII) e
#   acrescenta automaticamente um byte extra `0x00` ('\0' - terminador nulo) no
#   fim. Sem esse '\0', a syscall 4 (print_string) nao saberia onde parar e
#   continuaria a imprimir as strings seguintes na memoria!
# ==============================================================================
.data
    # --- Grupo 1: Menu principal e mensagens globais de controlo (usadas em M1 e fim) ---
    # str_menu      : Ecra completo do menu principal; impresso no inicio de `menu:`.
    # str_op_inv    : Mensagem de erro quando o utilizador escolhe opcao fora de 0..5.
    # str_sem_dados : Aviso mostrado quando $t4 == 0 e o utilizador tenta opcoes 2, 3, 4 ou 5.
    # str_fim       : Mensagem de despedida impressa em `fim:` antes da syscall 10 (exit).
    str_menu:         .asciiz "\n---------------- MENU PRINCIPAL ----------------\n1 - Registar ou substituir as quatro temperaturas\n2 - Apresentar resumo estatistico e classificacao\n3 - Apresentar histograma textual\n4 - Codificar e descodificar as temperaturas (32 bits)\n5 - Analisar alertas para um limiar indicado pelo utilizador\n0 - Terminar o programa\n------------------------------------------------\nEscolha uma opcao: "
    str_op_inv:       .asciiz "\n[Erro] Opcao desconhecida. Tenta novamente.\n"
    str_sem_dados:    .asciiz "\nAinda nao existem dados registados.\n"
    str_fim:          .asciiz "\nPrograma terminado. Obrigado!\n"

    # --- Grupo 2: Nomes fixos das 4 cidades (reutilizados em M2, M3, M4 e M5) ---
    # Ordem oficial exigida pelo enunciado: 0=Porto, 1=Lisboa, 2=Faro, 3=Chaves.
    # Guardar os nomes uma so vez evita duplicar texto na memoria.
    str_porto:        .asciiz "Porto"
    str_lisboa:       .asciiz "Lisboa"
    str_faro:         .asciiz "Faro"
    str_chaves:       .asciiz "Chaves"

    # --- Grupo 3: Strings do Modulo 1 (Registo transacional de temperaturas) ---
    # str_reg_titulo : Cabecalho da opcao 1 (`registo:`).
    # str_ask_*      : Prompts individuais antes de cada syscall 5 (read_int).
    # str_temp_inv   : Erro transacional impresso em `reg_invalido:` se alguma temp nao estiver em [0, 40].
    # str_reg_ok     : Confirmacao impressa apos o commit nos registos $t0-$t4.
    str_reg_titulo:   .asciiz "\n--- Registo de Temperaturas (0 a 40 C) ---\n"
    str_ask_porto:    .asciiz "Temperatura do Porto: "
    str_ask_lisboa:   .asciiz "Temperatura de Lisboa: "
    str_ask_faro:     .asciiz "Temperatura de Faro: "
    str_ask_chaves:   .asciiz "Temperatura de Chaves: "
    str_temp_inv:     .asciiz "[Erro] Valor fora de [0, 40]. Operacao anulada; dados anteriores mantidos.\n"
    str_reg_ok:       .asciiz "Temperaturas registadas com sucesso!\n"

    # --- Grupo 4: Strings do Modulo 2 (Resumo estatistico e classificacao) ---
    # str_est_titulo  : Cabecalho da opcao 2 (`estatisticas:`).
    # str_dois_pontos : Separador ": " (usado em M2 e tambem reutilizado na descodificacao em M4).
    # str_graus_sep   : Texto " C - " colocado entre a temperatura e a classificacao.
    # str_frio/ameno/quente : Etiquetas de classificacao termica (0-9, 10-24, 25-40).
    # str_min / str_max     : Prefixos das linhas de minimo e maximo.
    # str_abre_par / str_fecha_par : Formata " C (Cidade)\n" no minimo e maximo.
    # str_soma / str_media  : Prefixos da soma total e da media inteira por defeito.
    # str_graus       : Sufixo " C\n" (usado na media em M2 e nos valores descodificados em M4).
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

    # --- Grupo 5: Strings do Modulo 3 (Histograma textual) ---
    # str_hist_titulo : Cabecalho da opcao 3 (`histograma:`).
    # str_hist_sep    : Separador " - " entre o nome da cidade e o numero (ex: "Porto - 12").
    # str_ast         : Um unico asterisco "*" (com '\0') impresso repetidamente num ciclo!
    #                   Nota de defesa: NAO e uma barra pre-fabricada ("*****"); cada '*' sai de 1 iteracao.
    str_hist_titulo:  .asciiz "\n--- Histograma Textual (cada * = 2 C) ---\n"
    str_hist_sep:     .asciiz " - "
    str_ast:          .asciiz "*"

    # --- Grupo 6: Strings do Modulo 4 (Codificacao e descodificacao a 32 bits) ---
    # str_cod_titulo  : Cabecalho da opcao 4 (`codificacao:`).
    # str_hex_lbl     : Prefixo "Palavra W (Hex): 0x" antes dos 8 digitos hexadecimais.
    # str_bin_lbl     : Prefixo "Palavra W (Bin): " antes dos 32 bits agrupados em 4 bytes.
    # str_desc_titulo : Subtitulo antes de listar os 4 bytes extraidos de W.
    # str_match_ok/err: Mensagens de verificacao comparando bytes extraidos vs $t0-$t3 originais.
    # str_hex_a..f    : Letras hexadecimais "A".."F" (valores 10..15) impressas com syscall 4,
    #                   evitando tabelas em memoria (`lb`) ou syscall 11 (`print_char`).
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

    # --- Grupo 7: Strings do Modulo 5 (Alertas configuraveis) ---
    # str_al_titulo   : Cabecalho da opcao 5 (`alertas:`).
    # str_ask_limiar  : Prompt para pedir o limiar inteiro L (0..40).
    # str_limiar_inv  : Erro caso o utilizador introduza L < 0 ou L > 40.
    # str_mask_lbl    : Prefixo antes de imprimir os 4 bits da mascara (Porto..Chaves).
    # str_cid_alerta  : Prefixo da lista textual de cidades em alerta.
    # str_nenhuma     : Texto impresso quando 0 cidades atingem o limiar ($t7 == 0).
    # str_virgula     : Separador ", " impresso apenas ENTRE cidades ativas (nunca antes da 1.a).
    # str_tot_alertas : Prefixo da contagem total de alertas ativos.
    str_al_titulo:    .asciiz "\n--- Analise de Alertas ---\n"
    str_ask_limiar:   .asciiz "Introduza o limiar L (0 a 40): "
    str_limiar_inv:   .asciiz "[Erro] Limiar fora de [0, 40]. Operacao rejeitada.\n"
    str_mask_lbl:     .asciiz "Mascara de alertas (Porto..Chaves): "
    str_cid_alerta:   .asciiz "Cidades com alerta: "
    str_nenhuma:      .asciiz "Nenhuma\n"
    str_virgula:      .asciiz ", "
    str_tot_alertas:  .asciiz "Total de alertas ativos: "

    # --- Grupo 8: Utilitarios gerais de formatacao ---
    # str_espaco : Um espaco em branco " " (usado no histograma M3 e entre bytes em M4).
    # nl         : Quebra de linha "\n" (newline) usada no fecho de varias linhas de output.
    str_espaco:       .asciiz " "
    nl:               .asciiz "\n"


# ==============================================================================
# SECCAO .text (SEGMENTO DE CODIGO / INSTRUCOES - A PARTIR DE 0x00400000)
# ==============================================================================
.text                         # Inicia o segmento de codigo executavel pelo CPU
.globl main                   # Torna o simbolo `main` global/visivel como ponto de arranque


# ------------------------------------------------------------------------------
# BLOCO: main (INICIALIZACAO DO SISTEMA)
# * Objetivo do bloco   : Limpar os registos persistentes ($t0-$t3 = 0) e marcar
#                         o sistema como "sem leituras validas" ($t4 = 0) no arranque.
# * Registos de entrada : Nenhum (estado inicial de arranque do MARS).
# * Registos alterados  : $t0, $t1, $t2, $t3, $t4.
# * Fluxo de saida      : [FALL-THROUGH] Cai diretamente na etiqueta `menu:` abaixo.
# ------------------------------------------------------------------------------
main:
    li   $t0, 0               # [pseudo] $t0 = 0 | C/Py: porto = 0  (expande para addiu $t0, $zero, 0)
    li   $t1, 0               # [pseudo] $t1 = 0 | C/Py: lisboa = 0
    li   $t2, 0               # [pseudo] $t2 = 0 | C/Py: faro = 0
    li   $t3, 0               # [pseudo] $t3 = 0 | C/Py: chaves = 0
    li   $t4, 0               # [pseudo] $t4 = 0 | C/Py: tem_dados = False (bloqueia opcoes 2..5 no inicio)
                              # [FALL-THROUGH] Nao ha jump aqui: o PC avanca sozinho para `menu:`!


# ==============================================================================
# MODULO 1 (PARTE A) - MENU PRINCIPAL E GESTAO DE ESTADO
# ==============================================================================

# ------------------------------------------------------------------------------
# BLOCO: menu
# * Objetivo do bloco   : Mostrar o menu principal, ler a opcao escolhida pelo
#                         utilizador e encaminhar para o modulo respetivo (ou erro).
# * Registos de entrada : $t0-$t3 (temperaturas atuais), $t4 (0=sem dados, 1=com dados).
# * Registos alterados  : $a0, $v0, $t5 (guarda a opcao lida). $t0-$t4 INTACTOS!
# * Fluxo de saida      : Salta para `fim` (0), `registo` (1), `menu_chk_*` (2..5),
#                         ou imprime erro por fall-through e volta a `menu`.
# ------------------------------------------------------------------------------
menu:
    la   $a0, str_menu        # [pseudo] $a0 = &str_menu (carrega endereco 32 bits via lui + ori)
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime o texto do menu principal na consola do MARS

    li   $v0, 5               # [pseudo] $v0 = 5 (servico syscall 5 = read_int)
    syscall                   # Pausa e le inteiro digitado pelo utilizador -> resultado fica em $v0
    move $t5, $v0             # [pseudo] $t5 = $v0 | C/Py: opcao = input_int() (salva antes de $v0 mudar!)

    beq  $t5, 0, fim          # [pseudo] if ($t5 == 0) goto fim          (comparacao com imediato 0)
    beq  $t5, 1, registo      # [pseudo] if ($t5 == 1) goto registo      (MARS usa $at para carregar 1)
    beq  $t5, 2, menu_chk_est # [pseudo] if ($t5 == 2) goto menu_chk_est (vai verificar se ja ha dados)
    beq  $t5, 3, menu_chk_hist # [pseudo] if ($t5 == 3) goto menu_chk_hist
    beq  $t5, 4, menu_chk_cod # [pseudo] if ($t5 == 4) goto menu_chk_cod
    beq  $t5, 5, menu_chk_alert # [pseudo] if ($t5 == 5) goto menu_chk_alert

    # [FALL-THROUGH] Se NENHUM dos 6 `beq` acima disparou, entao $t5 nao esta em 0..5!
    # Opcao desconhecida (ex: 9 ou -3) -> mostra erro e regressa ao topo do menu.
    la   $a0, str_op_inv      # [pseudo] $a0 = &str_op_inv (endereco da mensagem de opcao invalida)
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "\n[Erro] Opcao desconhecida. Tenta novamente.\n"
    j    menu                 # Salto incondicional (J-type nativo) de volta para `menu`

# ------------------------------------------------------------------------------
# BLOCOS GUARDA DE ESTADO: menu_chk_est / hist / cod / alert e menu_sem_dados
# * Objetivo do bloco   : Impedir a execucao das opcoes 2, 3, 4 e 5 enquanto nao
#                         existir pelo menos um registo valido ($t4 == 0).
# * Registos de entrada : $t4 (0 = sem dados registados; 1 = dados validos).
# * Registos alterados  : $a0, $v0 (apenas se $t4 == 0, para imprimir aviso).
# * Fluxo de saida      : Se $t4 == 0 -> `menu_sem_dados` -> `menu`;
#                         Se $t4 != 0 -> salta para `estatisticas`/`histograma`/`codificacao`/`alertas`.
# ------------------------------------------------------------------------------
menu_chk_est:
    beq  $t4, $zero, menu_sem_dados # [nativo] if ($t4 == 0) goto menu_sem_dados (usa registo $zero = 0)
    j    estatisticas               # [FALL-THROUGH se $t4 != 0] Tem dados! Salta para Modulo 2

menu_chk_hist:
    beq  $t4, $zero, menu_sem_dados # [nativo] if ($t4 == 0) goto menu_sem_dados
    j    histograma                 # [FALL-THROUGH se $t4 != 0] Tem dados! Salta para Modulo 3

menu_chk_cod:
    beq  $t4, $zero, menu_sem_dados # [nativo] if ($t4 == 0) goto menu_sem_dados
    j    codificacao                # [FALL-THROUGH se $t4 != 0] Tem dados! Salta para Modulo 4

menu_chk_alert:
    beq  $t4, $zero, menu_sem_dados # [nativo] if ($t4 == 0) goto menu_sem_dados
    j    alertas                    # [FALL-THROUGH se $t4 != 0] Tem dados! Salta para Modulo 5

menu_sem_dados:
    la   $a0, str_sem_dados   # [pseudo] $a0 = &str_sem_dados ("\nAinda nao existem dados registados.\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime o aviso obrigatorio de ausencia de dados
    j    menu                 # Regressa ao menu principal sem tocar em $t0-$t4


# ==============================================================================
# MODULO 1 (PARTE B) - REGISTO TRANSACIONAL DAS QUATRO TEMPERATURAS
# ==============================================================================
# CONCEITO DE DEFESA ORAL - PORQUE E "TRANSACIONAL" (TUDO-OU-NADA)?
#   Se guardassemos a leitura do Porto logo em $t0 e depois Lisboa falhasse (ex: 41),
#   o valor antigo do Porto ja teria sido destruido!
#   Solucao:
#     1) Lemos as 4 cidades para registos TEMPORARIOS de rascunho ($t5, $t6, $t7, $t8).
#     2) Mantemos uma flag de validade global da transacao em $t9 (comeca a 1 = valido).
#     3) Para cada cidade, se valor < 0 ou valor > 40, pomos $t9 = 0.
#     4) No fim (`reg_validar`), SO copiamos $t5..$t8 para $t0..$t3 ("COMMIT") se $t9 == 1!
#        Se $t9 == 0 ("ROLLBACK"), descartamos $t5..$t8 e $t0..$t4 ficam 100% intactos!
# ==============================================================================

# ------------------------------------------------------------------------------
# BLOCO: registo (e sub-etiquetas de leitura/validacao)
# * Objetivo do bloco   : Ler pela ordem fixa (Porto, Lisboa, Faro, Chaves) 4 inteiros,
#                         validar se todos pertencem a [0, 40] e atualizar $t0-$t4 so se
#                         todos forem validos.
# * Registos de entrada : $t0-$t4 (estado anterior, que sera preservado em caso de erro).
# * Registos alterados  : $a0, $v0, $t5 (rascunho Porto), $t6 (rascunho Lisboa),
#                         $t7 (rascunho Faro), $t8 (rascunho Chaves), $t9 (flag 1=ok/0=erro);
#                         $t0-$t4 (alterados APENAS no caminho de sucesso em `reg_validar`).
# * Fluxo de saida      : Termina sempre com `j menu` (via sucesso ou via `reg_invalido`).
# ------------------------------------------------------------------------------
registo:
    la   $a0, str_reg_titulo  # [pseudo] $a0 = &str_reg_titulo
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "\n--- Registo de Temperaturas (0 a 40 C) ---\n"

    li   $t9, 1               # [pseudo] $t9 = 1 | C/Py: valido = True (assume tudo ok ate prova em contrario)

    # --- 1.a Cidade: Porto -> buffer temporario $t5 ---
    la   $a0, str_ask_porto   # [pseudo] $a0 = &str_ask_porto ("Temperatura do Porto: ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Pede a temperatura do Porto no ecra
    li   $v0, 5               # [pseudo] $v0 = 5 (servico syscall 5 = read_int)
    syscall                   # Le inteiro do teclado para $v0
    move $t5, $v0             # [pseudo] $t5 = $v0 | C/Py: tmp_porto = v0 (NAO toca em $t0 ainda!)
    bltz $t5, reg_err_p       # [nativo] if ($t5 < 0) goto reg_err_p (rejeita negativos, ex: -1)
    ble  $t5, 40, reg_read_lx # [pseudo] if ($t5 <= 40) goto reg_read_lx (0 <= $t5 <= 40: salta o erro!)
reg_err_p:                    # [FALL-THROUGH] So cai aqui se $t5 > 40 (ou salta para aqui se $t5 < 0)
    li   $t9, 0               # [pseudo] $t9 = 0 | C/Py: valido = False (marca transacao como invalida)
                              # [FALL-THROUGH] Continua para ler Lisboa e consumir os 4 inputs da operacao

reg_read_lx:
    # --- 2.a Cidade: Lisboa -> buffer temporario $t6 ---
    la   $a0, str_ask_lisboa  # [pseudo] $a0 = &str_ask_lisboa ("Temperatura de Lisboa: ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Pede a temperatura de Lisboa
    li   $v0, 5               # [pseudo] $v0 = 5 (servico syscall 5 = read_int)
    syscall                   # Le inteiro do teclado para $v0
    move $t6, $v0             # [pseudo] $t6 = $v0 | C/Py: tmp_lisboa = v0 (NAO toca em $t1 ainda!)
    bltz $t6, reg_err_l       # [nativo] if ($t6 < 0) goto reg_err_l
    ble  $t6, 40, reg_read_faro # [pseudo] if ($t6 <= 40) goto reg_read_faro (valor valido em [0, 40])
reg_err_l:                    # [FALL-THROUGH se $t6 > 40, ou destino de salto se $t6 < 0]
    li   $t9, 0               # [pseudo] $t9 = 0 | C/Py: valido = False
                              # [FALL-THROUGH] Cai para `reg_read_faro`

reg_read_faro:
    # --- 3.a Cidade: Faro -> buffer temporario $t7 ---
    la   $a0, str_ask_faro    # [pseudo] $a0 = &str_ask_faro ("Temperatura de Faro: ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Pede a temperatura de Faro
    li   $v0, 5               # [pseudo] $v0 = 5 (servico syscall 5 = read_int)
    syscall                   # Le inteiro do teclado para $v0
    move $t7, $v0             # [pseudo] $t7 = $v0 | C/Py: tmp_faro = v0 (NAO toca em $t2 ainda!)
    bltz $t7, reg_err_f       # [nativo] if ($t7 < 0) goto reg_err_f
    ble  $t7, 40, reg_read_chaves # [pseudo] if ($t7 <= 40) goto reg_read_chaves (valor valido em [0, 40])
reg_err_f:                    # [FALL-THROUGH se $t7 > 40, ou destino de salto se $t7 < 0]
    li   $t9, 0               # [pseudo] $t9 = 0 | C/Py: valido = False
                              # [FALL-THROUGH] Cai para `reg_read_chaves`

reg_read_chaves:
    # --- 4.a Cidade: Chaves -> buffer temporario $t8 ---
    la   $a0, str_ask_chaves  # [pseudo] $a0 = &str_ask_chaves ("Temperatura de Chaves: ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Pede a temperatura de Chaves
    li   $v0, 5               # [pseudo] $v0 = 5 (servico syscall 5 = read_int)
    syscall                   # Le inteiro do teclado para $v0
    move $t8, $v0             # [pseudo] $t8 = $v0 | C/Py: tmp_chaves = v0 (NAO toca em $t3 ainda!)
    bltz $t8, reg_err_c       # [nativo] if ($t8 < 0) goto reg_err_c
    ble  $t8, 40, reg_validar # [pseudo] if ($t8 <= 40) goto reg_validar (salta o erro e vai decidir)
reg_err_c:                    # [FALL-THROUGH se $t8 > 40, ou destino de salto se $t8 < 0]
    li   $t9, 0               # [pseudo] $t9 = 0 | C/Py: valido = False
                              # [FALL-THROUGH] Cai diretamente em `reg_validar`

reg_validar:
    beq  $t9, $zero, reg_invalido # [nativo] if ($t9 == 0) goto reg_invalido (houve pelo menos 1 erro -> ABORTA!)

    # [FALL-THROUGH] Se chegou aqui, $t9 == 1 -> TODAS as 4 temperaturas estao em [0, 40]!
    # Fase de COMMIT atomico nos registos persistentes $t0-$t4:
    move $t0, $t5             # [pseudo] $t0 = $t5 | C/Py: porto  = tmp_porto
    move $t1, $t6             # [pseudo] $t1 = $t6 | C/Py: lisboa = tmp_lisboa
    move $t2, $t7             # [pseudo] $t2 = $t7 | C/Py: faro   = tmp_faro
    move $t3, $t8             # [pseudo] $t3 = $t8 | C/Py: chaves = tmp_chaves
    li   $t4, 1               # [pseudo] $t4 = 1   | C/Py: tem_dados = True (desbloqueia opcoes 2..5!)

    la   $a0, str_reg_ok      # [pseudo] $a0 = &str_reg_ok ("Temperaturas registadas com sucesso!\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Confirma sucesso ao utilizador
    j    menu                 # Volta ao menu principal com os novos dados ativos

reg_invalido:
    # Fase de ROLLBACK: nao tocamos em $t0-$t4! Se antes era (12,24,31,40), continua (12,24,31,40);
    # se ainda nao havia dados ($t4 == 0), continua sem dados ($t4 == 0).
    la   $a0, str_temp_inv    # [pseudo] $a0 = &str_temp_inv (mensagem de erro fora de [0, 40])
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Informa que a operacao foi anulada e os dados anteriores mantidos
    j    menu                 # Regressa ao menu principal


# ==============================================================================
# MODULO 2 - RESUMO ESTATISTICO E CLASSIFICACAO
# ==============================================================================

# ------------------------------------------------------------------------------
# BLOCO: estatisticas e est_loop (Listagem e Classificacao por Cidade)
# * Objetivo do bloco   : Percorrer as 4 cidades num ciclo ($t8 = 0..3), imprimir
#                         "<Cidade>: <Temp> C - <Classificacao>" segundo a tabela:
#                         0..9 -> Frio | 10..24 -> Ameno | 25..40 -> Quente.
# * Registos de entrada : $t0 (Porto), $t1 (Lisboa), $t2 (Faro), $t3 (Chaves).
# * Registos alterados  : $a0, $v0, $t5 (temperatura da cidade atual), $t8 (indice 0..3).
#                         $t0-$t4 permanecem 100% intactos!
# * Fluxo de saida      : Quando $t8 chega a 4, salta para `est_calc_minmax`.
# ------------------------------------------------------------------------------
estatisticas:
    la   $a0, str_est_titulo  # [pseudo] $a0 = &str_est_titulo
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "\n--- Resumo Estatistico e Classificacao ---\n"

    # Ciclo pelas 4 cidades (0=Porto, 1=Lisboa, 2=Faro, 3=Chaves) para listar e classificar
    li   $t8, 0               # [pseudo] $t8 = 0 | C/Py: i = 0 (contador do ciclo das cidades)
est_loop:
    bge  $t8, 4, est_calc_minmax # [pseudo] if ($t8 >= 4) goto est_calc_minmax (fim do ciclo for i in 0..3)

    # Selecionar ponteiro do nome ($a0) e temperatura ($t5) conforme o indice $t8:
    beq  $t8, 0, est_sel_porto   # [pseudo] if (i == 0) seleciona Porto
    beq  $t8, 1, est_sel_lisboa  # [pseudo] if (i == 1) seleciona Lisboa
    beq  $t8, 2, est_sel_faro    # [pseudo] if (i == 2) seleciona Faro
    # [FALL-THROUGH] Se i nao e 0, 1 nem 2 (e e < 4), entao obrigatoriamente i == 3 (Chaves)!
    la   $a0, str_chaves      # [pseudo] $a0 = &str_chaves
    move $t5, $t3             # [pseudo] $t5 = $t3 | C/Py: temp_atual = chaves
    j    est_print_linha      # Salta os outros `case` e vai imprimir a linha de Chaves

est_sel_porto:
    la   $a0, str_porto       # [pseudo] $a0 = &str_porto
    move $t5, $t0             # [pseudo] $t5 = $t0 | C/Py: temp_atual = porto
    j    est_print_linha      # Vai imprimir a linha do Porto

est_sel_lisboa:
    la   $a0, str_lisboa      # [pseudo] $a0 = &str_lisboa
    move $t5, $t1             # [pseudo] $t5 = $t1 | C/Py: temp_atual = lisboa
    j    est_print_linha      # Vai imprimir a linha de Lisboa

est_sel_faro:
    la   $a0, str_faro        # [pseudo] $a0 = &str_faro
    move $t5, $t2             # [pseudo] $t5 = $t2 | C/Py: temp_atual = faro
                              # [FALL-THROUGH] Cai diretamente em `est_print_linha` (evita um `j` redundante!)

est_print_linha:
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string; $a0 ja tem o nome da cidade!)
    syscall                   # Imprime "Porto" / "Lisboa" / "Faro" / "Chaves"

    la   $a0, str_dois_pontos # [pseudo] $a0 = &str_dois_pontos (": ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime ": "

    move $a0, $t5             # [pseudo] $a0 = $t5 (coloca o inteiro da temperatura como argumento)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o valor numerico da temperatura (ex: 12)

    la   $a0, str_graus_sep   # [pseudo] $a0 = &str_graus_sep (" C - ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime " C - "

    # Arvore de decisao para classificacao termica (sabendo que 0 <= $t5 <= 40):
    #   - Se $t5 < 10  (isto e, 0..9)   -> Frio
    #   - Senao, se $t5 < 25 (10..24)   -> Ameno
    #   - Senao (25..40)                -> Quente
    blt  $t5, 10, est_frio    # [pseudo] if (temp_atual < 10) goto est_frio  (cobre 0 a 9 C)
    blt  $t5, 25, est_ameno   # [pseudo] elif (temp_atual < 25) goto est_ameno (cobre 10 a 24 C)
    # [FALL-THROUGH] Se nao saltou nos dois `blt`, entao temp_atual >= 25 (cobre 25 a 40 C -> Quente)!
    la   $a0, str_quente      # [pseudo] $a0 = &str_quente ("Quente")
    j    est_print_class      # Salta `est_frio` e `est_ameno` para ir imprimir

est_frio:
    la   $a0, str_frio        # [pseudo] $a0 = &str_frio ("Frio")
    j    est_print_class      # Salta `est_ameno` para ir imprimir

est_ameno:
    la   $a0, str_ameno       # [pseudo] $a0 = &str_ameno ("Ameno")
                              # [FALL-THROUGH] Cai diretamente em `est_print_class`

est_print_class:
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Frio", "Ameno" ou "Quente"

    la   $a0, nl              # [pseudo] $a0 = &nl ("\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Muda de linha no fim da cidade atual

    addi $t8, $t8, 1          # [nativo] $t8 = $t8 + 1 | C/Py: i += 1
    j    est_loop             # Volta ao inicio do ciclo para a proxima cidade

# ------------------------------------------------------------------------------
# BLOCO: est_calc_minmax (Minimo, Maximo com Desempate, Soma e Media >> 2)
# * Objetivo do bloco   : Determinar temperatura minima e cidade, maxima e cidade
#                         (em empate prevalece a 1.a cidade na ordem Porto..Chaves),
#                         calcular a soma das 4 temperaturas e a media inteira (soma >> 2).
# * Registos de entrada : $t0 (Porto), $t1 (Lisboa), $t2 (Faro), $t3 (Chaves).
# * Registos alterados  : $a0, $v0, $t5 (min_val / max_val / soma), $t6 (id_cidade / media).
# * Fluxo de saida      : Termina com `j menu`.
# ------------------------------------------------------------------------------
est_calc_minmax:
    # --- CALCULO DO MINIMO ---
    # DETALHE DE DEFESA (DESEMPATE):
    #   O enunciado exige: "Em empate no minimo ou no maximo, prevalece a primeira cidade
    #   na ordem Porto, Lisboa, Faro e Chaves."
    #   Por isso usamos `bge` (salta/ignora se nova_temp >= min_atual)!
    #   So atualizamos o minimo se nova_temp < min_atual (comparacao ESTRITA `<`).
    #   Se for igual (`==`), o `bge` salta e conserva a cidade anterior!
    move $t5, $t0             # [pseudo] $t5 = $t0 | C/Py: min_val = porto (assume Porto como minimo inicial)
    li   $t6, 0               # [pseudo] $t6 = 0   | C/Py: min_id = 0 (0=Porto, 1=Lisboa, 2=Faro, 3=Chaves)

    bge  $t1, $t5, est_min_faro # [pseudo] if (lisboa >= min_val) nao atualiza (salta para Faro, preservando empate!)
    # [FALL-THROUGH] So entra aqui se lisboa < min_val:
    move $t5, $t1             # [pseudo] $t5 = $t1 | C/Py: min_val = lisboa
    li   $t6, 1               # [pseudo] $t6 = 1   | C/Py: min_id = 1 (Lisboa)

est_min_faro:
    bge  $t2, $t5, est_min_chaves # [pseudo] if (faro >= min_val) nao atualiza (salta para Chaves)
    # [FALL-THROUGH] So entra aqui se faro < min_val:
    move $t5, $t2             # [pseudo] $t5 = $t2 | C/Py: min_val = faro
    li   $t6, 2               # [pseudo] $t6 = 2   | C/Py: min_id = 2 (Faro)

est_min_chaves:
    bge  $t3, $t5, est_print_min  # [pseudo] if (chaves >= min_val) nao atualiza (vai imprimir)
    # [FALL-THROUGH] So entra aqui se chaves < min_val:
    move $t5, $t3             # [pseudo] $t5 = $t3 | C/Py: min_val = chaves
    li   $t6, 3               # [pseudo] $t6 = 3   | C/Py: min_id = 3 (Chaves)

est_print_min:
    la   $a0, str_min         # [pseudo] $a0 = &str_min ("Temperatura minima: ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Temperatura minima: "
    move $a0, $t5             # [pseudo] $a0 = $t5 (valor do minimo encontrado)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o numero do minimo
    la   $a0, str_abre_par    # [pseudo] $a0 = &str_abre_par (" C (")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime " C ("

    # Traduzir o ID da cidade em $t6 (0..3) para a string correspondente:
    beq  $t6, 0, est_min_n0   # [pseudo] if (min_id == 0) goto est_min_n0 (Porto)
    beq  $t6, 1, est_min_n1   # [pseudo] if (min_id == 1) goto est_min_n1 (Lisboa)
    beq  $t6, 2, est_min_n2   # [pseudo] if (min_id == 2) goto est_min_n2 (Faro)
    # [FALL-THROUGH] Se min_id nao e 0, 1 nem 2, entao min_id == 3 (Chaves):
    la   $a0, str_chaves      # [pseudo] $a0 = &str_chaves
    j    est_min_nfim         # Vai imprimir o nome
est_min_n0:
    la   $a0, str_porto       # [pseudo] $a0 = &str_porto
    j    est_min_nfim
est_min_n1:
    la   $a0, str_lisboa      # [pseudo] $a0 = &str_lisboa
    j    est_min_nfim
est_min_n2:
    la   $a0, str_faro        # [pseudo] $a0 = &str_faro
                              # [FALL-THROUGH] Cai diretamente em `est_min_nfim`
est_min_nfim:
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime o nome da cidade com temperatura minima
    la   $a0, str_fecha_par   # [pseudo] $a0 = &str_fecha_par (")\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Fecha parenteses e muda de linha

    # --- CALCULO DO MAXIMO ---
    # Mesma logica de desempate: usamos `ble` (salta se nova_temp <= max_atual),
    # atualizando APENAS quando nova_temp > max_atual (comparacao estrita `>`).
    move $t5, $t0             # [pseudo] $t5 = $t0 | C/Py: max_val = porto
    li   $t6, 0               # [pseudo] $t6 = 0   | C/Py: max_id = 0 (Porto)

    ble  $t1, $t5, est_max_faro # [pseudo] if (lisboa <= max_val) ignora (em empate ganha Porto!)
    # [FALL-THROUGH] So entra aqui se lisboa > max_val:
    move $t5, $t1             # [pseudo] $t5 = $t1 | C/Py: max_val = lisboa
    li   $t6, 1               # [pseudo] $t6 = 1   | C/Py: max_id = 1 (Lisboa)

est_max_faro:
    ble  $t2, $t5, est_max_chaves # [pseudo] if (faro <= max_val) ignora
    # [FALL-THROUGH] So entra aqui se faro > max_val:
    move $t5, $t2             # [pseudo] $t5 = $t2 | C/Py: max_val = faro
    li   $t6, 2               # [pseudo] $t6 = 2   | C/Py: max_id = 2 (Faro)

est_max_chaves:
    ble  $t3, $t5, est_print_max  # [pseudo] if (chaves <= max_val) ignora
    # [FALL-THROUGH] So entra aqui se chaves > max_val:
    move $t5, $t3             # [pseudo] $t5 = $t3 | C/Py: max_val = chaves
    li   $t6, 3               # [pseudo] $t6 = 3   | C/Py: max_id = 3 (Chaves)

est_print_max:
    la   $a0, str_max         # [pseudo] $a0 = &str_max ("Temperatura maxima: ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Temperatura maxima: "
    move $a0, $t5             # [pseudo] $a0 = $t5 (valor do maximo encontrado)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o numero do maximo
    la   $a0, str_abre_par    # [pseudo] $a0 = &str_abre_par (" C (")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime " C ("

    beq  $t6, 0, est_max_n0   # [pseudo] if (max_id == 0) goto est_max_n0 (Porto)
    beq  $t6, 1, est_max_n1   # [pseudo] if (max_id == 1) goto est_max_n1 (Lisboa)
    beq  $t6, 2, est_max_n2   # [pseudo] if (max_id == 2) goto est_max_n2 (Faro)
    # [FALL-THROUGH] Se max_id == 3 -> Chaves:
    la   $a0, str_chaves      # [pseudo] $a0 = &str_chaves
    j    est_max_nfim
est_max_n0:
    la   $a0, str_porto       # [pseudo] $a0 = &str_porto
    j    est_max_nfim
est_max_n1:
    la   $a0, str_lisboa      # [pseudo] $a0 = &str_lisboa
    j    est_max_nfim
est_max_n2:
    la   $a0, str_faro        # [pseudo] $a0 = &str_faro
                              # [FALL-THROUGH] Cai diretamente em `est_max_nfim`
est_max_nfim:
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime o nome da cidade com temperatura maxima
    la   $a0, str_fecha_par   # [pseudo] $a0 = &str_fecha_par (")\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Fecha parenteses e muda de linha

    # --- SOMA E MEDIA INTEIRA POR DEFEITO (OPERACAO BITWISE `srl` POR 2) ---
    # Explicacao Bitwise (Defesa Oral):
    #   Em binario sem sinal (soma esta entre 0 e 160), deslocar os bits `k` posicoes
    #   para a direita (`srl` = Shift Right Logical) divide o numero por 2^k e descarta
    #   os bits que saem pela direita (resto da divisao), realizando divisao inteira por defeito!
    #   Aqui k = 2 -> divide por 2^2 = 4.
    #   Exemplo de referencia: soma = 107 = 0b01101011 -> 107 >> 2 = 0b00011010 = 26 (resto 3 descartado).
    add  $t5, $t0, $t1        # [nativo] $t5 = $t0 + $t1 | C/Py: soma = porto + lisboa
    add  $t5, $t5, $t2        # [nativo] $t5 = $t5 + $t2 | C/Py: soma += faro
    add  $t5, $t5, $t3        # [nativo] $t5 = $t5 + $t3 | C/Py: soma += chaves (maximo possivel = 40*4 = 160)
    srl  $t6, $t5, 2          # [nativo] $t6 = $t5 >> 2  | C/Py: media = soma // 4 (deslocamento logico a direita de 2 bits)

    la   $a0, str_soma        # [pseudo] $a0 = &str_soma ("Soma das temperaturas: ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Soma das temperaturas: "
    move $a0, $t5             # [pseudo] $a0 = $t5 (soma total)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o inteiro da soma
    la   $a0, nl              # [pseudo] $a0 = &nl ("\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Muda de linha

    la   $a0, str_media       # [pseudo] $a0 = &str_media ("Media inteira (soma >> 2): ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Media inteira (soma >> 2): "
    move $a0, $t6             # [pseudo] $a0 = $t6 (media inteira calculada por shift)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o valor da media
    la   $a0, str_graus       # [pseudo] $a0 = &str_graus (" C\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime " C\n"

    j    menu                 # Regressa ao menu principal ($t0-$t4 nunca foram alterados!)


# ==============================================================================
# MODULO 3 - HISTOGRAMA TEXTUAL (cada '*' = 2 C completos -> temperatura >> 1)
# ==============================================================================

# ------------------------------------------------------------------------------
# BLOCO: histograma, hist_loop, hist_draw e hist_ast_loop
# * Objetivo do bloco   : Para cada cidade (0..3), imprimir "<Cidade> - <Temp>" e
#                         desenhar num ciclo interno `Temp >> 1` asteriscos '*'.
#                         Para 0 C ou 1 C (`Temp >> 1 == 0`), produz barra vazia
#                         sem imprimir espaco desnecessario a direita.
# * Registos de entrada : $t0 (Porto), $t1 (Lisboa), $t2 (Faro), $t3 (Chaves).
# * Registos alterados  : $a0, $v0, $t5 (temp da cidade), $t6 (n.o de '*' restantes),
#                         $t8 (indice externo da cidade 0..3). $t0-$t4 INTACTOS!
# * Fluxo de saida      : Quando $t8 chega a 4 (`bge $t8, 4, menu`), salta direto para `menu`.
# ------------------------------------------------------------------------------
histograma:
    la   $a0, str_hist_titulo # [pseudo] $a0 = &str_hist_titulo
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "\n--- Histograma Textual (cada * = 2 C) ---\n"

    li   $t8, 0               # [pseudo] $t8 = 0 | C/Py: cidade_idx = 0 (ciclo externo: 4 cidades)
hist_loop:
    bge  $t8, 4, menu         # [pseudo] if (cidade_idx >= 4) goto menu (terminou as 4 linhas -> volta ao menu!)

    # Seleciona nome ($a0) e temperatura ($t5) consoante cidade_idx ($t8):
    beq  $t8, 0, hist_c0      # [pseudo] if (cidade_idx == 0) goto hist_c0 (Porto)
    beq  $t8, 1, hist_c1      # [pseudo] if (cidade_idx == 1) goto hist_c1 (Lisboa)
    beq  $t8, 2, hist_c2      # [pseudo] if (cidade_idx == 2) goto hist_c2 (Faro)
    # [FALL-THROUGH] Se cidade_idx == 3 -> Chaves:
    la   $a0, str_chaves      # [pseudo] $a0 = &str_chaves
    move $t5, $t3             # [pseudo] $t5 = $t3 | C/Py: temp = chaves
    j    hist_draw            # Salta para desenhar a linha de Chaves

hist_c0:
    la   $a0, str_porto       # [pseudo] $a0 = &str_porto
    move $t5, $t0             # [pseudo] $t5 = $t0 | C/Py: temp = porto
    j    hist_draw            # Salta para desenhar a linha do Porto

hist_c1:
    la   $a0, str_lisboa      # [pseudo] $a0 = &str_lisboa
    move $t5, $t1             # [pseudo] $t5 = $t1 | C/Py: temp = lisboa
    j    hist_draw            # Salta para desenhar a linha de Lisboa

hist_c2:
    la   $a0, str_faro        # [pseudo] $a0 = &str_faro
    move $t5, $t2             # [pseudo] $t5 = $t2 | C/Py: temp = faro
                              # [FALL-THROUGH] Cai diretamente em `hist_draw`!

hist_draw:
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string; $a0 ja aponta para a cidade)
    syscall                   # Imprime o nome da cidade

    la   $a0, str_hist_sep    # [pseudo] $a0 = &str_hist_sep (" - ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime " - "

    move $a0, $t5             # [pseudo] $a0 = $t5 (valor inteiro da temperatura)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o numero da temperatura (ex: 31)

    # --- OPERACAO BITWISE: COMPRIMENTO DA BARRA = temperatura >> 1 ---
    # Explicacao Bitwise (Defesa Oral):
    #   Deslocar 1 bit para a direita (`srl` por 1) descarta o bit menos significativo (bit 0,
    #   que indica se o numero e impar) e divide por 2^1 = 2 (divisao inteira por defeito).
    #   Exemplos:
    #     0 (0b000000) >> 1 = 0  asteriscos (barra vazia)
    #     1 (0b000001) >> 1 = 0  asteriscos (1 C nao completa 2 C -> barra vazia!)
    #    12 (0b001100) >> 1 = 6  asteriscos
    #    31 (0b011111) >> 1 = 15 asteriscos (o bit 0 = 1 perde-se -> 31 // 2 = 15)
    srl  $t6, $t5, 1          # [nativo] $t6 = $t5 >> 1 | C/Py: num_ast = temp // 2
    blez $t6, hist_ast_done   # [nativo] if (num_ast <= 0) goto hist_ast_done (evita imprimir espaco em barra vazia!)

    # [FALL-THROUGH] So imprime o espaco separador " " quando existe pelo menos 1 asterisco ($t6 >= 1):
    la   $a0, str_espaco      # [pseudo] $a0 = &str_espaco (" ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime " " antes do primeiro '*'

    # Ciclo interno de desenho da barra: while ($t6 > 0) { print("*"); $t6--; }
hist_ast_loop:
    blez $t6, hist_ast_done   # [nativo] if ($t6 <= 0) goto hist_ast_done (ja imprimiu todos os '*')
    la   $a0, str_ast         # [pseudo] $a0 = &str_ast ("*")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime 1 asterisco '*'
    addi $t6, $t6, -1         # [nativo] $t6 = $t6 - 1 | C/Py: num_ast -= 1
    j    hist_ast_loop        # Repete o ciclo interno ate $t6 chegar a 0

hist_ast_done:
    la   $a0, nl              # [pseudo] $a0 = &nl ("\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Fecha a linha da cidade atual com '\n'

    addi $t8, $t8, 1          # [nativo] $t8 = $t8 + 1 | C/Py: cidade_idx += 1
    j    hist_loop            # Avanca para a proxima cidade no ciclo externo


# ==============================================================================
# MODULO 4 - CODIFICACAO E DESCODIFICACAO COMPACTA EM 32 BITS
# ==============================================================================
# ESQUEMA BITWISE DA PALAVRA W (32 BITS = 4 CAMPOS DE 8 BITS / 1 BYTE CADA):
#
#   Bits:  31      24 | 23      16 | 15       8 | 7        0
#         +-----------+------------+------------+-----------+
#   W  =  |   Porto   |   Lisboa   |    Faro    |  Chaves   |
#         +-----------+------------+------------+-----------+
#   Ex.:  | 12 (0x0C) | 24 (0x18)  | 31 (0x1F)  | 40 (0x28) | -> W = 0x0C181F28
#
#   Porque nao ha colisao entre cidades ao fazer OR (`|`)?
#   Porque cada temperatura foi validada em [0, 40] (cabe em 6 bits, logo cabe
#   folgada num byte 0..255, tendo sempre os 24 bits superiores a zero!).
# ==============================================================================

# ------------------------------------------------------------------------------
# BLOCO: codificacao (Parte 1: Empacotamento de W em $t5)
# * Objetivo do bloco   : Construir W = (Porto << 24) | (Lisboa << 16) | (Faro << 8) | Chaves.
# * Registos de entrada : $t0 (Porto), $t1 (Lisboa), $t2 (Faro), $t3 (Chaves).
# * Registos alterados  : $a0, $v0, $t5 (guarda W ate ao fim do M4!), $t6 (rascunho de shift).
# * Fluxo de saida      : [FALL-THROUGH] Segue para a impressao hexadecimal de W.
# ------------------------------------------------------------------------------
codificacao:
    la   $a0, str_cod_titulo  # [pseudo] $a0 = &str_cod_titulo
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "\n--- Codificacao Compacta (32 bits) ---\n"

    # Passo a passo do empacotamento bitwise com exemplo (12, 24, 31, 40) = (0x0C, 0x18, 0x1F, 0x28):
    sll  $t5, $t0, 24         # [nativo] $t5 = Porto << 24   | Ex: 0x0000000C << 24 = 0x0C000000 (bits 31..24)
    sll  $t6, $t1, 16         # [nativo] $t6 = Lisboa << 16  | Ex: 0x00000018 << 16 = 0x00180000 (bits 23..16)
    or   $t5, $t5, $t6        # [nativo] $t5 = $t5 | $t6     | Ex: 0x0C000000 | 0x00180000 = 0x0C180000
    sll  $t6, $t2, 8          # [nativo] $t6 = Faro << 8     | Ex: 0x0000001F << 8  = 0x00001F00 (bits 15..8)
    or   $t5, $t5, $t6        # [nativo] $t5 = $t5 | $t6     | Ex: 0x0C180000 | 0x00001F00 = 0x0C181F00
    or   $t5, $t5, $t3        # [nativo] $t5 = $t5 | Chaves  | Ex: 0x0C181F00 | 0x00000028 = 0x0C181F28 (bits 7..0)
                              # ATENCAO: $t5 guarda W intacto ate ao fim da descodificacao!

# ------------------------------------------------------------------------------
# BLOCO: cod_hex_loop (Parte 2: Impressao de W em Hexadecimal - 8 nibbles de 4 bits)
# * Objetivo do bloco   : Imprimir os 8 digitos hexadecimais de W (da esquerda para a direita)
#                         usando apenas shifts fixos (`srl` 28 e `sll` 4), sem syscall 34.
# * Registos de entrada : $t5 (palavra W de 32 bits).
# * Registos alterados  : $a0, $v0, $t6 (contador 8..0), $t7 (copia deslizante de W),
#                         $t8 (valor do nibble atual 0..15). $t5 e $t0-$t4 INTACTOS!
# * Fluxo de saida      : Quando $t6 == 0, salta para `cod_hex_done`.
# ------------------------------------------------------------------------------
    la   $a0, str_hex_lbl     # [pseudo] $a0 = &str_hex_lbl ("Palavra W (Hex): 0x")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime o prefixo "Palavra W (Hex): 0x"

    # TRUQUE BITWISE (COMO EVITAR SHIFT VARIAVEL `srlv`):
    #   Em vez de deslocar W por 28, 24, 20... bits, copiamos W para $t7.
    #   Em cada iteracao:
    #     1) `srl $t8, $t7, 28` puxa os 4 bits do topo (bits 31..28) para os bits 3..0
    #        e preenche os 28 bits da esquerda com ZEROS (logo 0 <= $t8 <= 15!).
    #     2) `sll $t7, $t7, 4` empurra $t7 4 bits para a esquerda, trazendo o proximo
    #        nibble para a janela do topo (bits 31..28)!
    move $t7, $t5             # [pseudo] $t7 = $t5 | C/Py: temp_w = W (copia para nao estragar $t5!)
    li   $t6, 8               # [pseudo] $t6 = 8   | C/Py: nibbles_restantes = 8 (32 bits / 4 bits = 8 digitos hex)
cod_hex_loop:
    blez $t6, cod_hex_done    # [nativo] if (nibbles_restantes <= 0) goto cod_hex_done
    srl  $t8, $t7, 28         # [nativo] $t8 = temp_w >> 28 (logico/sem sinal -> isola nibble superior 0..15)
    blt  $t8, 10, cod_hex_num # [pseudo] if ($t8 < 10) goto cod_hex_num (digito 0..9 imprime direto com print_int!)
    # [FALL-THROUGH] Se $t8 >= 10, e uma letra hexadecimal (10='A', 11='B', ..., 15='F'):
    beq  $t8, 10, cod_hex_a   # [pseudo] if ($t8 == 10) goto cod_hex_a ("A")
    beq  $t8, 11, cod_hex_b   # [pseudo] if ($t8 == 11) goto cod_hex_b ("B")
    beq  $t8, 12, cod_hex_c   # [pseudo] if ($t8 == 12) goto cod_hex_c ("C")
    beq  $t8, 13, cod_hex_d   # [pseudo] if ($t8 == 13) goto cod_hex_d ("D")
    beq  $t8, 14, cod_hex_e   # [pseudo] if ($t8 == 14) goto cod_hex_e ("E")
    # [FALL-THROUGH] Se $t8 esta em 10..15 e nao e 10..14, so pode ser 15 ("F")!
    la   $a0, str_hex_f       # [pseudo] $a0 = &str_hex_f ("F")
    j    cod_hex_str          # Salta para imprimir a letra
cod_hex_a:
    la   $a0, str_hex_a       # [pseudo] $a0 = &str_hex_a ("A")
    j    cod_hex_str
cod_hex_b:
    la   $a0, str_hex_b       # [pseudo] $a0 = &str_hex_b ("B")
    j    cod_hex_str
cod_hex_c:
    la   $a0, str_hex_c       # [pseudo] $a0 = &str_hex_c ("C")
    j    cod_hex_str
cod_hex_d:
    la   $a0, str_hex_d       # [pseudo] $a0 = &str_hex_d ("D")
    j    cod_hex_str
cod_hex_e:
    la   $a0, str_hex_e       # [pseudo] $a0 = &str_hex_e ("E")
                              # [FALL-THROUGH] Cai diretamente em `cod_hex_str`!
cod_hex_str:
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime a letra "A".."F"
    j    cod_hex_next         # Salta `cod_hex_num` e vai deslocar para o proximo nibble
cod_hex_num:
    move $a0, $t8             # [pseudo] $a0 = $t8 (inteiro entre 0 e 9)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o digito decimal 0..9
                              # [FALL-THROUGH] Cai diretamente em `cod_hex_next`!
cod_hex_next:
    sll  $t7, $t7, 4          # [nativo] $t7 = $t7 << 4 | Descarta o nibble ja impresso e sobe o seguinte para 31..28
    addi $t6, $t6, -1         # [nativo] $t6 = $t6 - 1  | C/Py: nibbles_restantes -= 1
    j    cod_hex_loop         # Repete para os restantes nibbles

cod_hex_done:
    la   $a0, nl              # [pseudo] $a0 = &nl ("\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Muda de linha apos os 8 digitos hexadecimais

# ------------------------------------------------------------------------------
# BLOCO: cod_bin_loop (Parte 3: Impressao de W em Binario - 32 bits em 4 grupos de 8)
# * Objetivo do bloco   : Imprimir os 32 bits de W (bit 31 ate bit 0) separados por
#                         espaco a cada 8 bits, SEM usar a syscall 35 do MARS e SEM
#                         deixar espaco extra a seguir ao ultimo bit.
# * Registos de entrada : $t5 (palavra W de 32 bits).
# * Registos alterados  : $a0, $v0, $t6 (bits restantes 32..0), $t7 (contador de byte 0..8),
#                         $t8 (copia deslizante de W), $t9 (bit atual 0 ou 1).
# * Fluxo de saida      : Quando $t6 chega a 0, salta para `cod_bin_done`.
# ------------------------------------------------------------------------------
    la   $a0, str_bin_lbl     # [pseudo] $a0 = &str_bin_lbl ("Palavra W (Bin): ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Palavra W (Bin): "

    move $t8, $t5             # [pseudo] $t8 = $t5 | C/Py: temp_w = W (nova copia de trabalho de W)
    li   $t6, 32              # [pseudo] $t6 = 32  | C/Py: bits_restantes = 32
    li   $t7, 0               # [pseudo] $t7 = 0   | C/Py: bits_no_grupo = 0 (conta de 0 ate 8 para por espaco)
cod_bin_loop:
    blez $t6, cod_bin_done    # [nativo] if (bits_restantes <= 0) goto cod_bin_done
    # EXTRACAO DO BIT MAIS SIGNIFICATIVO (MSB - Bit 31):
    #   `srl` desloca 31 bits para a direita preenchendo com zeros a esquerda!
    #   Por que usar `srl` e NAO `sra` (aritmetico)? Porque se o bit 31 fosse 1, `sra`
    #   preencheria com 1s dando -1 (`0xFFFFFFFF`), enquanto `srl` da sempre 0 ou 1!
    srl  $t9, $t8, 31         # [nativo] $t9 = temp_w >>> 31 (resultado garantido: 0 ou 1)
    move $a0, $t9             # [pseudo] $a0 = $t9 (0 ou 1)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime '0' ou '1'

    sll  $t8, $t8, 1          # [nativo] $t8 = $t8 << 1 | Empurra o proximo bit para a posicao 31!
    addi $t7, $t7, 1          # [nativo] $t7 = $t7 + 1  | C/Py: bits_no_grupo += 1
    addi $t6, $t6, -1         # [nativo] $t6 = $t6 - 1  | C/Py: bits_restantes -= 1
    blez $t6, cod_bin_done    # [nativo] IMPORTANTE: se acabou o bit 32 ($t6 == 0), sai ANTES de imprimir espaco!
    bne  $t7, 8, cod_bin_loop # [pseudo] if (bits_no_grupo != 8) continua o ciclo sem espaco

    # [FALL-THROUGH] Se chegou aqui, imprimiu exatamente 8 bits ($t7 == 8) e ainda faltam bits ($t6 > 0):
    la   $a0, str_espaco      # [pseudo] $a0 = &str_espaco (" ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime o espaco separador entre bytes (apos os bits 24, 16 e 8)
    li   $t7, 0               # [pseudo] $t7 = 0 | Reinicia o contador do grupo de 8 bits
    j    cod_bin_loop         # Continua para o proximo grupo de 8 bits

cod_bin_done:
    la   $a0, nl              # [pseudo] $a0 = &nl ("\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Muda de linha no fim dos 32 bits

# ------------------------------------------------------------------------------
# BLOCO: Descodificacao de W (cod_dec_lx / faro / chaves / cod_check_match)
# * Objetivo do bloco   : Extrair os 4 campos de 8 bits de W ($t5) usando deslocamentos
#                         (`srl`) e mascara (`andi 0xFF`), imprimir cada valor e
#                         confirmar se coincidem todos com $t0, $t1, $t2 e $t3.
# * Registos de entrada : $t5 (W), $t0 (Porto), $t1 (Lisboa), $t2 (Faro), $t3 (Chaves).
# * Registos alterados  : $a0, $v0, $t6 (valor descodificado de cada cidade),
#                         $t9 (flag 1 = todos coincidem; 0 = divergencia).
# * Fluxo de saida      : Termina com `j menu`.
# ------------------------------------------------------------------------------
    la   $a0, str_desc_titulo # [pseudo] $a0 = &str_desc_titulo ("Valores descodificados de W:\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime o subtitulo da descodificacao

    li   $t9, 1               # [pseudo] $t9 = 1 | C/Py: tudo_igual = True

    # --- Descodificar Porto (bits 31..24 de W): (W >> 24) & 0xFF ---
    # Explicacao da mascara `0xFF`:
    #   0xFF em binario de 32 bits e `00000000 00000000 00000000 11111111`.
    #   O `andi` faz `1 & bit = bit` nos 8 bits baixos (conserva-os) e `0 & bit = 0`
    #   nos 24 bits superiores (limpa qualquer lixo das cidades a esquerda!).
    srl  $t6, $t5, 24         # [nativo] $t6 = W >> 24      | Traz o byte do Porto (31..24) para 7..0
    andi $t6, $t6, 0xFF       # [nativo] $t6 = $t6 & 0xFF   | Isola apenas os 8 bits menos significativos
    la   $a0, str_porto       # [pseudo] $a0 = &str_porto ("Porto")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Porto"
    la   $a0, str_dois_pontos # [pseudo] $a0 = &str_dois_pontos (": ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime ": "
    move $a0, $t6             # [pseudo] $a0 = $t6 (Porto descodificado)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o valor recuperado do Porto
    la   $a0, str_graus       # [pseudo] $a0 = &str_graus (" C\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime " C\n"
    beq  $t6, $t0, cod_dec_lx # [nativo] if (porto_dec == $t0) goto cod_dec_lx (coincide com o original!)
    # [FALL-THROUGH] Se nao coincidiu:
    li   $t9, 0               # [pseudo] $t9 = 0 | C/Py: tudo_igual = False

cod_dec_lx:
    # --- Descodificar Lisboa (bits 23..16 de W): (W >> 16) & 0xFF ---
    # Aqui o `andi 0xFF` e OBRIGATORIO! Porque `W >> 16` deixa `[00 | 00 | Porto | Lisboa]`;
    # sem `& 0xFF`, os bits do Porto continuariam nos bits 15..8!
    srl  $t6, $t5, 16         # [nativo] $t6 = W >> 16      | Traz Lisboa para 7..0 (Porto fica em 15..8)
    andi $t6, $t6, 0xFF       # [nativo] $t6 = $t6 & 0xFF   | Apaga o Porto (bits 15..8) e isola Lisboa!
    la   $a0, str_lisboa      # [pseudo] $a0 = &str_lisboa ("Lisboa")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Lisboa"
    la   $a0, str_dois_pontos # [pseudo] $a0 = &str_dois_pontos (": ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime ": "
    move $a0, $t6             # [pseudo] $a0 = $t6 (Lisboa descodificada)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o valor recuperado de Lisboa
    la   $a0, str_graus       # [pseudo] $a0 = &str_graus (" C\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime " C\n"
    beq  $t6, $t1, cod_dec_faro # [nativo] if (lisboa_dec == $t1) goto cod_dec_faro
    # [FALL-THROUGH] Se divergiu:
    li   $t9, 0               # [pseudo] $t9 = 0 | C/Py: tudo_igual = False

cod_dec_faro:
    # --- Descodificar Faro (bits 15..8 de W): (W >> 8) & 0xFF ---
    srl  $t6, $t5, 8          # [nativo] $t6 = W >> 8       | Traz Faro para 7..0 (Porto e Lisboa ficam acima)
    andi $t6, $t6, 0xFF       # [nativo] $t6 = $t6 & 0xFF   | Apaga Porto e Lisboa (bits 23..8) e isola Faro!
    la   $a0, str_faro        # [pseudo] $a0 = &str_faro ("Faro")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Faro"
    la   $a0, str_dois_pontos # [pseudo] $a0 = &str_dois_pontos (": ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime ": "
    move $a0, $t6             # [pseudo] $a0 = $t6 (Faro descodificado)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o valor recuperado de Faro
    la   $a0, str_graus       # [pseudo] $a0 = &str_graus (" C\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime " C\n"
    beq  $t6, $t2, cod_dec_chaves # [nativo] if (faro_dec == $t2) goto cod_dec_chaves
    # [FALL-THROUGH] Se divergiu:
    li   $t9, 0               # [pseudo] $t9 = 0 | C/Py: tudo_igual = False

cod_dec_chaves:
    # --- Descodificar Chaves (bits 7..0 de W): W & 0xFF ---
    # Chaves ja mora nos bits 7..0, logo nao precisa de `srl` (deslocamento e 0); basta a mascara `0xFF`!
    andi $t6, $t5, 0xFF       # [nativo] $t6 = W & 0xFF     | Apaga bits 31..8 e isola o byte de Chaves (7..0)
    la   $a0, str_chaves      # [pseudo] $a0 = &str_chaves ("Chaves")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Chaves"
    la   $a0, str_dois_pontos # [pseudo] $a0 = &str_dois_pontos (": ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime ": "
    move $a0, $t6             # [pseudo] $a0 = $t6 (Chaves descodificada)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o valor recuperado de Chaves
    la   $a0, str_graus       # [pseudo] $a0 = &str_graus (" C\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime " C\n"
    beq  $t6, $t3, cod_check_match # [nativo] if (chaves_dec == $t3) goto cod_check_match
    # [FALL-THROUGH] Se divergiu:
    li   $t9, 0               # [pseudo] $t9 = 0 | C/Py: tudo_igual = False

cod_check_match:
    beq  $t9, $zero, cod_mismatch # [nativo] if (tudo_igual == 0) goto cod_mismatch
    # [FALL-THROUGH] $t9 == 1 -> Os 4 bytes extraidos bateram 100% certo com $t0..$t3!
    la   $a0, str_match_ok    # [pseudo] $a0 = &str_match_ok
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Verificacao: Os valores descodificados coincidem com os originais.\n"
    j    menu                 # Regressa ao menu principal

cod_mismatch:
    la   $a0, str_match_err   # [pseudo] $a0 = &str_match_err
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime mensagem de erro de coincidencia
    j    menu                 # Regressa ao menu principal


# ==============================================================================
# MODULO 5 - ALERTAS CONFIGURAVEIS (MASCARA DE 4 BITS: BIT 3=PORTO .. BIT 0=CHAVES)
# ==============================================================================
# ESTRUTURA DA MASCARA DE 4 BITS EM $t6:
#
#   Posicao do bit :   Bit 3   |   Bit 2   |   Bit 1   |   Bit 0
#   Peso decimal   :  8 (2^3)  |  4 (2^2)  |  2 (2^1)  |  1 (2^0)
#   Binario        :   1000    |   0100    |   0010    |   0001
#   Cidade         :   Porto   |  Lisboa   |   Faro    |  Chaves
#
#   Regra: bit = 1 se Temperatura >= Limiar L; bit = 0 se Temperatura < Limiar L.
#   Exemplo com (12, 24, 31, 40) e L = 25:
#     Porto(12<25)->0 | Lisboa(24<25)->0 | Faro(31>=25)->1 | Chaves(40>=25)->1
#     Mascara = 0b0011 = 2 + 1 = 3.
# ==============================================================================

# ------------------------------------------------------------------------------
# BLOCO: alertas (Leitura/Validacao do Limiar L e Construcao da Mascara em $t6)
# * Objetivo do bloco   : Ler o limiar inteiro L, rejeitar se L fora de [0, 40]
#                         sem alterar $t0-$t4, e ativar os bits 3..0 de $t6 com `ori`.
# * Registos de entrada : $t0 (Porto), $t1 (Lisboa), $t2 (Faro), $t3 (Chaves).
# * Registos alterados  : $a0, $v0, $t5 (limiar L e depois contador), $t6 (mascara 0..15).
# * Fluxo de saida      : Se L invalido -> `al_invalido` -> `menu`;
#                         Se L valido   -> [FALL-THROUGH] / salta para `al_print_mask`.
# ------------------------------------------------------------------------------
alertas:
    la   $a0, str_al_titulo   # [pseudo] $a0 = &str_al_titulo ("\n--- Analise de Alertas ---\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime o titulo do Modulo 5

    la   $a0, str_ask_limiar  # [pseudo] $a0 = &str_ask_limiar ("Introduza o limiar L (0 a 40): ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Pede o limiar L ao utilizador
    li   $v0, 5               # [pseudo] $v0 = 5 (servico syscall 5 = read_int)
    syscall                   # Le o inteiro L para $v0
    move $t5, $v0             # [pseudo] $t5 = $v0 | C/Py: L = input_int()

    # Validar L em [0, 40] (se falhar, salta para `al_invalido` sem tocar em $t0-$t4!):
    bltz $t5, al_invalido     # [nativo] if (L < 0) goto al_invalido
    bgt  $t5, 40, al_invalido # [pseudo] if (L > 40) goto al_invalido

    # [FALL-THROUGH] L e valido (0 <= L <= 40)! Construir mascara de 4 bits em $t6:
    li   $t6, 0               # [pseudo] $t6 = 0 | C/Py: mask = 0b0000 (comeca com todos os alertas desligados)

    blt  $t0, $t5, al_chk_lx  # [pseudo] if (porto < L) nao ha alerta no Porto -> salta o `ori`
    # [FALL-THROUGH] porto >= L -> liga o Bit 3 (peso 8 = 0b1000) com OR imediato:
    ori  $t6, $t6, 8          # [nativo] $t6 = $t6 | 8 | C/Py: mask |= 0b1000 (Porto ativo)
al_chk_lx:
    blt  $t1, $t5, al_chk_faro # [pseudo] if (lisboa < L) salta Lisboa
    # [FALL-THROUGH] lisboa >= L -> liga o Bit 2 (peso 4 = 0b0100):
    ori  $t6, $t6, 4          # [nativo] $t6 = $t6 | 4 | C/Py: mask |= 0b0100 (Lisboa ativa)
al_chk_faro:
    blt  $t2, $t5, al_chk_chaves # [pseudo] if (faro < L) salta Faro
    # [FALL-THROUGH] faro >= L -> liga o Bit 1 (peso 2 = 0b0010):
    ori  $t6, $t6, 2          # [nativo] $t6 = $t6 | 2 | C/Py: mask |= 0b0010 (Faro ativo)
al_chk_chaves:
    blt  $t3, $t5, al_print_mask # [pseudo] if (chaves < L) salta Chaves
    # [FALL-THROUGH] chaves >= L -> liga o Bit 0 (peso 1 = 0b0001):
    ori  $t6, $t6, 1          # [nativo] $t6 = $t6 | 1 | C/Py: mask |= 0b0001 (Chaves ativa)

# ------------------------------------------------------------------------------
# BLOCO: al_print_mask e al_mask_loop (Impressao Binaria de 4 Digitos e Contagem)
# * Objetivo do bloco   : Imprimir os 4 bits da mascara (do bit 3 ao bit 0) e somar
#                         quantos bits valem 1 num acumulador ($t7) dentro do ciclo.
# * Registos de entrada : $t6 (mascara de 4 bits nos bits 3..0).
# * Registos alterados  : $a0, $v0, $t5 (contador 4..0, pois L ja nao e preciso!),
#                         $t7 (total de alertas 0..4), $t8 (mascara alinhada ao bit 31),
#                         $t9 (bit extraido 0 ou 1). $t6 fica INTACTO para listar cidades!
# * Fluxo de saida      : Quando $t5 chega a 0, salta para `al_mask_done`.
# ------------------------------------------------------------------------------
al_print_mask:
    la   $a0, str_mask_lbl    # [pseudo] $a0 = &str_mask_lbl ("Mascara de alertas (Porto..Chaves): ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime o rotulo da mascara

    # EXPLICACAO BITWISE DO ALINHAMENTO (`sll $t8, $t6, 28`):
    #   $t6 tem os 4 bits nos lugares 3..0: `0000...0000 [b3 b2 b1 b0]`.
    #   Ao deslocar 28 posicoes para a esquerda (`3 + 28 = 31`), encostamos `b3` ao topo
    #   da palavra de 32 bits (bit 31): `[b3 b2 b1 b0] 0000...0000`!
    #   Assim repetimos 4 vezes a mesma extracao limpa: `bit = $t8 >>> 31`, seguida de `$t8 <<= 1`.
    li   $t7, 0               # [pseudo] $t7 = 0        | C/Py: total_alertas = 0
    sll  $t8, $t6, 28         # [nativo] $t8 = $t6 << 28| Alinha os bits 3..0 com os bits 31..28 (preserva $t6!)
    li   $t5, 4               # [pseudo] $t5 = 4        | C/Py: faltam = 4 (4 digitos binarios por imprimir)
al_mask_loop:
    blez $t5, al_mask_done    # [nativo] if (faltam <= 0) goto al_mask_done
    srl  $t9, $t8, 31         # [nativo] $t9 = $t8 >>> 31 (isola o bit 31 -> vale exatamente 0 ou 1!)
    add  $t7, $t7, $t9        # [nativo] $t7 = $t7 + $t9  | C/Py: total_alertas += bit (soma 1 se ativo, 0 se inativo!)
    move $a0, $t9             # [pseudo] $a0 = $t9 (0 ou 1)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o digito '0' ou '1' da mascara
    sll  $t8, $t8, 1          # [nativo] $t8 = $t8 << 1   | Sobe o proximo bit da mascara para o bit 31
    addi $t5, $t5, -1         # [nativo] $t5 = $t5 - 1    | C/Py: faltam -= 1
    j    al_mask_loop         # Repete para os 4 bits

al_mask_done:
    la   $a0, nl              # [pseudo] $a0 = &nl ("\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Muda de linha apos imprimir os 4 digitos binarios

# ------------------------------------------------------------------------------
# BLOCO: Listagem das Cidades em Alerta, Total e Rejeicao de Limiar
# * Objetivo do bloco   : Se $t7 == 0 imprimir "Nenhuma"; caso contrario testar cada
#                         bit de $t6 com `andi` (8, 4, 2, 1), separando cidades por
#                         ", " usando a flag $t8, e no fim imprimir o total $t7.
# * Registos de entrada : $t6 (mascara de 4 bits), $t7 (total de alertas ativos).
# * Registos alterados  : $a0, $v0, $t8 (flag ja_imprimiu_alguma: 0 ou 1), $t9 (teste bit).
# * Fluxo de saida      : Termina sempre com `j menu`.
# ------------------------------------------------------------------------------
    la   $a0, str_cid_alerta  # [pseudo] $a0 = &str_cid_alerta ("Cidades com alerta: ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Cidades com alerta: "

    beq  $t7, $zero, al_sem_alertas # [nativo] if (total_alertas == 0) goto al_sem_alertas ("Nenhuma\n")
    # [FALL-THROUGH] Existe pelo menos 1 cidade em alerta ($t7 >= 1):
    # COMO FUNCIONA A FLAG DA VIRGULA ($t8):
    #   $t8 comeca a 0 ("ainda nao imprimi nenhuma cidade nesta linha").
    #   A PRIMEIRA cidade ativa que aparecer ve $t8 == 0 -> NAO imprime ", ", imprime o
    #   seu nome e muda $t8 para 1! Todas as cidades ativas seguintes vao ver $t8 == 1 ->
    #   imprimem ", " ANTES do seu nome! Assim nunca sobra virgula no inicio nem no fim.
    li   $t8, 0               # [pseudo] $t8 = 0 | C/Py: precisa_virgula = False

    # --- Testar Porto (Bit 3 -> mascara 8 = 0b1000) ---
    # NOTA DE DEFESA: `andi $t9, $t6, 8` devolve `0` (se inativo) ou `8` (se ativo, NAO `1`!).
    # Por isso testamos `beq $t9, $zero` (e zero?) em vez de comparar com 1!
    andi $t9, $t6, 8          # [nativo] $t9 = mask & 8 (isola bit 3: 0 se desligado, 8 se ligado)
    beq  $t9, $zero, al_list_lx # [nativo] if ((mask & 8) == 0) Porto nao tem alerta -> avanca para Lisboa
    # [FALL-THROUGH] Porto tem alerta (e como e a 1.a cidade testada, nunca leva virgula antes):
    la   $a0, str_porto       # [pseudo] $a0 = &str_porto ("Porto")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Porto"
    li   $t8, 1               # [pseudo] $t8 = 1 | C/Py: precisa_virgula = True (proximas cidades levam ", "!)

al_list_lx:
    # --- Testar Lisboa (Bit 2 -> mascara 4 = 0b0100) ---
    andi $t9, $t6, 4          # [nativo] $t9 = mask & 4 (0 se desligado, 4 se ligado)
    beq  $t9, $zero, al_list_faro # [nativo] if ((mask & 4) == 0) Lisboa sem alerta -> avanca para Faro
    beq  $t8, $zero, al_lx_no_comma # [nativo] if (precisa_virgula == 0) Lisboa e a 1.a impressa -> salta a virgula!
    # [FALL-THROUGH] Porto ja foi impresso ($t8 == 1), logo imprime ", " antes de "Lisboa":
    la   $a0, str_virgula     # [pseudo] $a0 = &str_virgula (", ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime ", "
al_lx_no_comma:
    la   $a0, str_lisboa      # [pseudo] $a0 = &str_lisboa ("Lisboa")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Lisboa"
    li   $t8, 1               # [pseudo] $t8 = 1 | C/Py: precisa_virgula = True

al_list_faro:
    # --- Testar Faro (Bit 1 -> mascara 2 = 0b0010) ---
    andi $t9, $t6, 2          # [nativo] $t9 = mask & 2 (0 se desligado, 2 se ligado)
    beq  $t9, $zero, al_list_chaves # [nativo] if ((mask & 2) == 0) Faro sem alerta -> avanca para Chaves
    beq  $t8, $zero, al_faro_no_comma # [nativo] if (precisa_virgula == 0) Faro e a 1.a impressa -> salta a virgula!
    # [FALL-THROUGH] Ja houve cidade antes ($t8 == 1) -> imprime ", ":
    la   $a0, str_virgula     # [pseudo] $a0 = &str_virgula (", ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime ", "
al_faro_no_comma:
    la   $a0, str_faro        # [pseudo] $a0 = &str_faro ("Faro")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Faro"
    li   $t8, 1               # [pseudo] $t8 = 1 | C/Py: precisa_virgula = True

al_list_chaves:
    # --- Testar Chaves (Bit 0 -> mascara 1 = 0b0001) ---
    andi $t9, $t6, 1          # [nativo] $t9 = mask & 1 (0 se desligado, 1 se ligado)
    beq  $t9, $zero, al_list_done # [nativo] if ((mask & 1) == 0) Chaves sem alerta -> fecha linha
    beq  $t8, $zero, al_chaves_no_comma # [nativo] if (precisa_virgula == 0) Chaves e a unica impressa -> sem virgula!
    # [FALL-THROUGH] Ja houve cidade antes ($t8 == 1) -> imprime ", ":
    la   $a0, str_virgula     # [pseudo] $a0 = &str_virgula (", ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime ", "
al_chaves_no_comma:
    la   $a0, str_chaves      # [pseudo] $a0 = &str_chaves ("Chaves")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Chaves"
                              # [FALL-THROUGH] Cai diretamente em `al_list_done`

al_list_done:
    la   $a0, nl              # [pseudo] $a0 = &nl ("\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Fecha a linha da lista de cidades com '\n'
    j    al_print_total       # Salta `al_sem_alertas` (senao imprimiria "Nenhuma" por cima!)

al_sem_alertas:
    la   $a0, str_nenhuma     # [pseudo] $a0 = &str_nenhuma ("Nenhuma\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Nenhuma\n" (ja inclui '\n')
                              # [FALL-THROUGH] Cai diretamente em `al_print_total`!

al_print_total:
    la   $a0, str_tot_alertas # [pseudo] $a0 = &str_tot_alertas ("Total de alertas ativos: ")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime "Total de alertas ativos: "
    move $a0, $t7             # [pseudo] $a0 = $t7 (contagem 0..4 calculada no ciclo `al_mask_loop`)
    li   $v0, 1               # [pseudo] $v0 = 1 (servico syscall 1 = print_int)
    syscall                   # Imprime o total de alertas ativos
    la   $a0, nl              # [pseudo] $a0 = &nl ("\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Muda de linha
    j    menu                 # Regressa ao menu principal ($t0-$t4 intactos!)

al_invalido:
    la   $a0, str_limiar_inv  # [pseudo] $a0 = &str_limiar_inv ("[Erro] Limiar fora de [0, 40]. Operacao rejeitada.\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime erro de limiar invalido
    j    menu                 # Regressa ao menu sem alterar temperaturas guardadas


# ==============================================================================
# ENCERRAMENTO DO PROGRAMA (OPCAO 0 DO MENU)
# ==============================================================================

# ------------------------------------------------------------------------------
# BLOCO: fim
# * Objetivo do bloco   : Apresentar mensagem final e terminar a execucao limpa
#                         no MARS atraves da chamada de sistema `exit` (10).
# * Registos de entrada : Nenhum necessario.
# * Registos alterados  : $a0, $v0.
# * Fluxo de saida      : Termina o processo no simulador MARS (nao retorna).
# ------------------------------------------------------------------------------
fim:
    la   $a0, str_fim         # [pseudo] $a0 = &str_fim ("\nPrograma terminado. Obrigado!\n")
    li   $v0, 4               # [pseudo] $v0 = 4 (servico syscall 4 = print_string)
    syscall                   # Imprime a mensagem de encerramento

    li   $v0, 10              # [pseudo] $v0 = 10 (servico syscall 10 = exit / terminar programa)
    syscall                   # Encerra a execucao de forma limpa no MARS (sem cair fora da memoria!)
