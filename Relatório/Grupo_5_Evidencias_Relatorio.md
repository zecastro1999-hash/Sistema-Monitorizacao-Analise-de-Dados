# Evidências de Testes e Depuração — Grupo 5 (`Grupo_5_programa.asm`)

**Unidade Curricular:** Arquitetura e Organização de Computadores (Assembly MIPS — MARS 32 bits)  
**Ficheiro auditado e testado:** `Grupo_5_programa.asm`  
**Resultado Global da Bateria Automatizada:** **17/17 testes aprovados (100,0%)**

## 1. Distribuição de Responsabilidades por Módulo

| Módulo | Descrição Funcional | Responsável |
| :--- | :--- | :--- |
| **M1** | Menu Principal, Gestão de Estado (`$t4`) e Registo Transacional (`$t0–$t3`) | José Castro |
| **M2** | Resumo Estatístico (Mínimo, Máximo c/ desempate, Soma, Média `>> 2`) e Classificação | Lana Dias |
| **M3** | Histograma Textual por Ciclos (`temperatura >> 1`, barra vazia em `0` e `1` °C) | Libonina Nawa |
| **M4** | Codificação/Descodificação Compacta em 32 bits (Hexadecimal e Binário agrupado) | Santiago Fonseca |
| **M5** | Alertas Configuráveis (Validação de Limiar `L`, Máscara de 4 bits e Contagem) | Manuel Taboada |
| **Integração** | Unificação dos 5 módulos, preservação de `$t0–$t4` e testes globais cruzados | Grupo 5 |

## 2. Evidência de Depuração (Rasto de Falha Identificada e Corrigida)

Durante a fase de integração dos cinco módulos num único ficheiro (`Grupo_5_programa.asm`), a tentativa de montagem/execução inicial no simulador MARS 4.5 falhou devido à ausência da etiqueta de entrada `alertas:` no **Módulo 5**, referenciada pela instrução de salto `j alertas` na validação de estado do menu principal (linha 134).

### 2.1. Erro Original no MARS (Antes da Correção)

Comando executado:
```powershell
java -jar Mars4_5.jar nc sm Grupo_5_programa.asm
```

Saída literal de erro devolvida pelo assemblador do MARS:
```text
Error in C:\Users\José Castro\Documents\Algoritmia e Programação\Aulas\Assembly\Grupo_5_programa.asm line 134 column 10: Symbol "alertas" not found in symbol table.

Processing terminated due to errors.
```

### 2.2. Diagnóstico e Correção Aplicada (Antes vs. Depois)

- **Causa raiz:** Na limpeza dos separadores de comentários entre o Módulo 4 (`codificacao`) e o Módulo 5, a etiqueta global de destino `alertas:` (linha 689) foi omitida antes de `la $a0, str_al_titulo`. Além de impedir a montagem (`Symbol "alertas" not found`), a ausência de etiqueta violava o contrato de pontos de entrada identificáveis (`menu`, `registo`, `estatisticas`, `histograma`, `codificacao`, `alertas` e `fim`).
- **Correção:** Reposição da etiqueta `alertas:` imediatamente no início do bloco do Módulo 5 (linha 689).

**Antes (linhas 687–692):**
```mips
# M5 - ALERTAS CONFIGURAVEIS (mascara de 4 bits: bit 3=Porto .. bit 0=Chaves)

    la   $a0, str_al_titulo
    li   $v0, 4
    syscall
```

**Depois (linhas 687–693):**
```mips
# M5 - ALERTAS CONFIGURAVEIS (mascara de 4 bits: bit 3=Porto .. bit 0=Chaves)

alertas:
    la   $a0, str_al_titulo
    li   $v0, 4
    syscall
```

### 2.3. Verificação Após Correção

Após a correção, a montagem isolada (`java -jar Mars4_5.jar a nc sm Grupo_5_programa.asm`) concluiu com **código de saída `0` (zero erros e zero avisos)**, e todos os testes do Módulo 5 (`T11`, `T12`, `T17`) e de integração (`T13`, `T14`) passaram integralmente.

## 3. Tabela Completa de Testes Executados no MARS (`T01`–`T17`)

| ID | Módulo | Situação de Teste | Entradas (Input) | Saída Esperada | Saída Observada (MARS) | Resultado | Responsável |
| :---: | :---: | :--- | :--- | :--- | :--- | :---: | :--- |
| **T01** | M1 | Abrir opção 2 antes da opção 1 (sem dados registados) | `2 -> 0` | Mensagem "Ainda nao existem dados registados." e regresso ao menu. | Ainda nao existem dados registados. | **PASSOU** | José Castro |
| **T02** | M1 | Abrir opções 3, 4 e 5 antes de registar temperaturas | `3 -> 4 -> 5 -> 0` | Mensagem "Ainda nao existem dados registados." apresentada nas 3 opções (3, 4 e 5). | Ainda nao existem dados registados. ; Ainda nao existem dados registados. ; Ainda nao existem dados registados. | **PASSOU** | José Castro |
| **T03** | M1 | Introduzir opção de menu inválida (9) | `9 -> 0` | Rejeição com "[Erro] Opcao desconhecida. Tenta novamente." e regresso ao menu. | [Erro] Opcao desconhecida. Tenta novamente. | **PASSOU** | José Castro |
| **T04** | M1 | Registar 12, 24, 31, 40; tentar registar -1 numa cidade (-1, 20, 20, 20); confirmar estado com opção 2 | `1 (12, 24, 31, 40) -> 1 (-1, 20, 20, 20) -> 2 -> 0` | Rejeição por valor fora de [0, 40]; dados anteriores (12, 24, 31, 40; Soma=107; Média=26) mantidos. | Temperaturas registadas com sucesso! ; [Erro] Valor fora de [0, 40]. Operacao anulada; dados anteriores mantidos. ; Porto: 12 C - Ameno ; Lisboa: 24 C - Ameno ; Faro: 31 C - Quente ; Chaves: 40 C - Quente ; Temperatura minima: 12 C (Porto) ; Temperatura maxima: 40 C (Chaves) ; Soma das temperaturas: 107 ; Media inteira (soma >> 2): 26 C | **PASSOU** | José Castro |
| **T05** | M1 | Registar 12, 24, 31, 40; tentar registar 41 numa cidade (10, 41, 20, 30); confirmar estado com opção 2 | `1 (12, 24, 31, 40) -> 1 (10, 41, 20, 30) -> 2 -> 0` | Rejeição por valor fora de [0, 40]; dados anteriores (12, 24, 31, 40; Soma=107; Média=26) conservados. | Temperaturas registadas com sucesso! ; [Erro] Valor fora de [0, 40]. Operacao anulada; dados anteriores mantidos. ; Porto: 12 C - Ameno ; Lisboa: 24 C - Ameno ; Faro: 31 C - Quente ; Chaves: 40 C - Quente ; Temperatura minima: 12 C (Porto) ; Temperatura maxima: 40 C (Chaves) ; Soma das temperaturas: 107 ; Media inteira (soma >> 2): 26 C | **PASSOU** | José Castro |
| **T06** | M1/M2/M3 | Registar 0, 0, 0, 0 e executar resumo estatístico (opção 2) e histograma (opção 3) | `1 (0, 0, 0, 0) -> 2 -> 3 -> 0` | Todas Frio; Mín=0 C (Porto); Máx=0 C (Porto); Soma=0; Média=0 C; 4 barras vazias sem asteriscos. | Temperaturas registadas com sucesso! ; Porto: 0 C - Frio ; Lisboa: 0 C - Frio ; Faro: 0 C - Frio ; Chaves: 0 C - Frio ; Temperatura minima: 0 C (Porto) ; Temperatura maxima: 0 C (Porto) ; Soma das temperaturas: 0 ; Media inteira (soma >> 2): 0 C ; Porto - 0 ; Lisboa - 0 ; Faro - 0 ; Chaves - 0 | **PASSOU** | José Castro, Lana Dias, Libonina Nawa |
| **T07** | M2 | Resumo estatístico e classificação para valores de referência (12, 24, 31, 40) | `1 (12, 24, 31, 40) -> 2 -> 0` | Ameno, Ameno, Quente, Quente; Mín=12 C (Porto); Máx=40 C (Chaves); Soma=107; Média=26 C. | Temperaturas registadas com sucesso! ; Porto: 12 C - Ameno ; Lisboa: 24 C - Ameno ; Faro: 31 C - Quente ; Chaves: 40 C - Quente ; Temperatura minima: 12 C (Porto) ; Temperatura maxima: 40 C (Chaves) ; Soma das temperaturas: 107 ; Media inteira (soma >> 2): 26 C | **PASSOU** | Lana Dias |
| **T08** | M3 | Histograma textual para valores de referência (12, 24, 31, 40) | `1 (12, 24, 31, 40) -> 3 -> 0` | Barras com 6, 12, 15 e 20 asteriscos respetivamente. | Temperaturas registadas com sucesso! ; Porto - 12 ****** ; Lisboa - 24 ************ ; Faro - 31 *************** ; Chaves - 40 ******************** | **PASSOU** | Libonina Nawa |
| **T09** | M4 | Codificação hexadecimal em 32 bits e descodificação de 12, 24, 31, 40 | `1 (12, 24, 31, 40) -> 4 -> 0` | Palavra W (Hex): 0x0C181F28; valores descodificados 12, 24, 31, 40; confirmação de coincidência. | Temperaturas registadas com sucesso! ; Palavra W (Hex): 0x0C181F28 ; Palavra W (Bin): 00001100 00011000 00011111 00101000 ; Valores descodificados de W: ; Porto: 12 C ; Lisboa: 24 C ; Faro: 31 C ; Chaves: 40 C ; Verificacao: Os valores descodificados coincidem com os originais. | **PASSOU** | Santiago Fonseca |
| **T10** | M4 | Representação binária de 32 bits (4 grupos de 8 bits) para 12, 24, 31, 40 | `1 (12, 24, 31, 40) -> 4 -> 0` | Palavra W (Bin): 00001100 00011000 00011111 00101000 (sem espaço extra no fim). | Temperaturas registadas com sucesso! ; Palavra W (Hex): 0x0C181F28 ; Palavra W (Bin): 00001100 00011000 00011111 00101000 ; Valores descodificados de W: ; Porto: 12 C ; Lisboa: 24 C ; Faro: 31 C ; Chaves: 40 C ; Verificacao: Os valores descodificados coincidem com os originais. | **PASSOU** | Santiago Fonseca |
| **T11** | M5 | Análise de alertas com valores T07 (12, 24, 31, 40) e limiar L = 25 | `1 (12, 24, 31, 40) -> 5 (L=25) -> 0` | Máscara 0011; Cidades com alerta: Faro, Chaves; Total de alertas ativos: 2. | Temperaturas registadas com sucesso! ; Mascara de alertas (Porto..Chaves): 0011 ; Cidades com alerta: Faro, Chaves ; Total de alertas ativos: 2 | **PASSOU** | Manuel Taboada |
| **T12** | M5 | Análise de alertas com valores T07 e limiar inválido L = 41 + confirmação de estado | `1 (12, 24, 31, 40) -> 5 (L=41) -> 2 -> 0` | Limiar rejeitado ([Erro] Limiar fora de [0, 40]); temperaturas 12, 24, 31, 40 preservadas. | Temperaturas registadas com sucesso! ; [Erro] Limiar fora de [0, 40]. Operacao rejeitada. ; Porto: 12 C - Ameno ; Lisboa: 24 C - Ameno ; Faro: 31 C - Quente ; Chaves: 40 C - Quente ; Temperatura minima: 12 C (Porto) ; Temperatura maxima: 40 C (Chaves) ; Soma das temperaturas: 107 ; Media inteira (soma >> 2): 26 C | **PASSOU** | Manuel Taboada |
| **T13** | Integração | Substituir registo (12, 24, 31, 40 -> 5, 15, 25, 35) e validar opções 2, 3, 4 e 5 (L=20) | `1 (12,24,31,40) -> 1 (5,15,25,35) -> 2 -> 3 -> 4 -> 5 (L=20) -> 0` | Soma=80, Média=20 C; barras 2, 7, 12, 17; Hex 0x050F1923; Alertas 0011 (Faro, Chaves; Total=2). | Temperaturas registadas com sucesso! ; Temperaturas registadas com sucesso! ; Porto: 5 C - Frio ; Lisboa: 15 C - Ameno ; Faro: 25 C - Quente ; Chaves: 35 C - Quente ; Temperatura minima: 5 C (Porto) ; Temperatura maxima: 35 C (Chaves) ; Soma das temperaturas: 80 ; Media inteira (soma >> 2): 20 C ; Porto - 5 ** ; Lisboa - 15 ******* ; Faro - 25 ************ ; Chaves - 35 ***************** ; Palavra W (Hex): 0x050F1923 ; Palavra W (Bin): 00000101 00001111 00011001 00100011 ; Valores descodificados de W: ; Porto: 5 C ; Lisboa: 15 C ; Faro: 25 C ; Chaves: 35 C ; Verificacao: Os valores descodificados coincidem com os originais. ; Mascara de alertas (Porto..Chaves): 0011 ; Cidades com alerta: Faro, Chaves ; Total de alertas ativos: 2 | **PASSOU** | Grupo 5 |
| **T14** | Integração | Execução contínua na mesma sessão: 1 (12,24,31,40) -> 2 -> 4 -> 3 -> 5 (L=25) -> 2 -> 0 | `1 (12,24,31,40) -> 2 -> 4 -> 3 -> 5 (L=25) -> 2 -> 0` | Sem perda de estado em $t0-$t4 (resumo idêntico no início e fim), todos os módulos corretos e saída limpa. | Temperaturas registadas com sucesso! ; Porto: 12 C - Ameno ; Lisboa: 24 C - Ameno ; Faro: 31 C - Quente ; Chaves: 40 C - Quente ; Temperatura minima: 12 C (Porto) ; Temperatura maxima: 40 C (Chaves) ; Soma das temperaturas: 107 ; Media inteira (soma >> 2): 26 C ; Palavra W (Hex): 0x0C181F28 ; Palavra W (Bin): 00001100 00011000 00011111 00101000 ; Valores descodificados de W: ; Porto: 12 C ; Lisboa: 24 C ; Faro: 31 C ; Chaves: 40 C ; Verificacao: Os valores descodificados coincidem com os originais. ; Porto - 12 ****** ; Lisboa - 24 ************ ; Faro - 31 *************** ; Chaves - 40 ******************** ; Mascara de alertas (Porto..Chaves): 0011 ; Cidades com alerta: Faro, Chaves ; Total de alertas ativos: 2 ; Porto: 12 C - Ameno ; Lisboa: 24 C - Ameno ; Faro: 31 C - Quente ; Chaves: 40 C - Quente ; Temperatura minima: 12 C (Porto) ; Temperatura maxima: 40 C (Chaves) ; Soma das temperaturas: 107 ; Media inteira (soma >> 2): 26 C ; Programa terminado. Obrigado! | **PASSOU** | Grupo 5 |
| **T15** | M2 | Empate total nas quatro cidades (20, 20, 20, 20) — regra de desempate | `1 (20, 20, 20, 20) -> 2 -> 0` | Prevalece a 1.ª cidade na ordem fixa: Mín=20 C (Porto) e Máx=20 C (Porto); Soma=80; Média=20 C. | Temperaturas registadas com sucesso! ; Porto: 20 C - Ameno ; Lisboa: 20 C - Ameno ; Faro: 20 C - Ameno ; Chaves: 20 C - Ameno ; Temperatura minima: 20 C (Porto) ; Temperatura maxima: 20 C (Porto) ; Soma das temperaturas: 80 ; Media inteira (soma >> 2): 20 C | **PASSOU** | Lana Dias |
| **T16** | M2/M3 | Fronteiras de classificação e divisão inteira por 2 com 1 °C (1, 9, 10, 25) | `1 (1, 9, 10, 25) -> 2 -> 3 -> 0` | Classificações: Frio, Frio, Ameno, Quente; Histograma com 0, 4, 5 e 12 asteriscos. | Temperaturas registadas com sucesso! ; Porto: 1 C - Frio ; Lisboa: 9 C - Frio ; Faro: 10 C - Ameno ; Chaves: 25 C - Quente ; Temperatura minima: 1 C (Porto) ; Temperatura maxima: 25 C (Chaves) ; Soma das temperaturas: 45 ; Media inteira (soma >> 2): 11 C ; Porto - 1 ; Lisboa - 9 **** ; Faro - 10 ***** ; Chaves - 25 ************ | **PASSOU** | Lana Dias, Libonina Nawa |
| **T17** | M5 | Extremos de alertas com 10, 15, 20, 25: zero alertas (L=30) e todas em alerta (L=10) | `1 (10, 15, 20, 25) -> 5 (L=30) -> 5 (L=10) -> 0` | L=30 -> Máscara 0000, Nenhuma, Total 0; L=10 -> Máscara 1111, Porto, Lisboa, Faro, Chaves, Total 4. | Temperaturas registadas com sucesso! ; Mascara de alertas (Porto..Chaves): 0000 ; Cidades com alerta: Nenhuma ; Total de alertas ativos: 0 ; Mascara de alertas (Porto..Chaves): 1111 ; Cidades com alerta: Porto, Lisboa, Faro, Chaves ; Total de alertas ativos: 4 | **PASSOU** | Manuel Taboada |

## 4. Rastos e Outputs Literais do MARS nos Casos Principais

### 4.1. Caso `T06` — Temperaturas Nulas (`0, 0, 0, 0`) e Barras Vazias
**Entradas (`stdin`):** `1 (0, 0, 0, 0) -> 2 -> 3 -> 0`
```text
--- Registo de Temperaturas (0 a 40 C) ---
Temperaturas registadas com sucesso!
--- Resumo Estatistico e Classificacao ---
Porto: 0 C - Frio
Lisboa: 0 C - Frio
Faro: 0 C - Frio
Chaves: 0 C - Frio
Temperatura minima: 0 C (Porto)
Temperatura maxima: 0 C (Porto)
Soma das temperaturas: 0
Media inteira (soma >> 2): 0 C
--- Histograma Textual (cada * = 2 C) ---
Porto - 0
Lisboa - 0
Faro - 0
Chaves - 0
Programa terminado. Obrigado!
```

### 4.2. Casos de Referência `T07` a `T11` (`Porto=12, Lisboa=24, Faro=31, Chaves=40`)

#### T07 (M2) — Resumo Estatístico e Classificação
**Entradas (`stdin`):** `1 (12, 24, 31, 40) -> 2 -> 0`
```text
--- Registo de Temperaturas (0 a 40 C) ---
Temperaturas registadas com sucesso!
--- Resumo Estatistico e Classificacao ---
Porto: 12 C - Ameno
Lisboa: 24 C - Ameno
Faro: 31 C - Quente
Chaves: 40 C - Quente
Temperatura minima: 12 C (Porto)
Temperatura maxima: 40 C (Chaves)
Soma das temperaturas: 107
Media inteira (soma >> 2): 26 C
Programa terminado. Obrigado!
```

#### T08 (M3) — Histograma Textual
**Entradas (`stdin`):** `1 (12, 24, 31, 40) -> 3 -> 0`
```text
--- Registo de Temperaturas (0 a 40 C) ---
Temperaturas registadas com sucesso!
--- Histograma Textual (cada * = 2 C) ---
Porto - 12 ******
Lisboa - 24 ************
Faro - 31 ***************
Chaves - 40 ********************
Programa terminado. Obrigado!
```

#### T09 & T10 (M4) — Codificação Hexadecimal, Binária (32 bits) e Descodificação
**Entradas (`stdin`):** `1 (12, 24, 31, 40) -> 4 -> 0`
```text
--- Registo de Temperaturas (0 a 40 C) ---
Temperaturas registadas com sucesso!
--- Codificacao Compacta (32 bits) ---
Palavra W (Hex): 0x0C181F28
Palavra W (Bin): 00001100 00011000 00011111 00101000
Valores descodificados de W:
Porto: 12 C
Lisboa: 24 C
Faro: 31 C
Chaves: 40 C
Verificacao: Os valores descodificados coincidem com os originais.
Programa terminado. Obrigado!
```

#### T11 (M5) — Alertas Configuráveis para Limiar L = 25
**Entradas (`stdin`):** `1 (12, 24, 31, 40) -> 5 (L=25) -> 0`
```text
--- Registo de Temperaturas (0 a 40 C) ---
Temperaturas registadas com sucesso!
--- Analise de Alertas ---
Mascara de alertas (Porto..Chaves): 0011
Cidades com alerta: Faro, Chaves
Total de alertas ativos: 2
Programa terminado. Obrigado!
```

### 4.3. Caso `T14` — Sessão Contínua Multi-Módulo (`2 -> 4 -> 3 -> 5 -> 2 -> 0`)
Comprova a persistência inalterada dos registos `$t0–$t4` ao longo de múltiplas operações consecutivas sem reiniciar o MARS (o segundo resumo estatístico reproduz exatamente os mesmos valores do primeiro).

**Entradas (`stdin`):** `1 (12,24,31,40) -> 2 -> 4 -> 3 -> 5 (L=25) -> 2 -> 0`
```text
---------------- MENU PRINCIPAL ----------------
1 - Registar ou substituir as quatro temperaturas
2 - Apresentar resumo estatistico e classificacao
3 - Apresentar histograma textual
4 - Codificar e descodificar as temperaturas (32 bits)
5 - Analisar alertas para um limiar indicado pelo utilizador
0 - Terminar o programa
------------------------------------------------
Escolha uma opcao: 
--- Registo de Temperaturas (0 a 40 C) ---
Temperatura do Porto: Temperatura de Lisboa: Temperatura de Faro: Temperatura de Chaves: Temperaturas registadas com sucesso!

---------------- MENU PRINCIPAL ----------------
1 - Registar ou substituir as quatro temperaturas
2 - Apresentar resumo estatistico e classificacao
3 - Apresentar histograma textual
4 - Codificar e descodificar as temperaturas (32 bits)
5 - Analisar alertas para um limiar indicado pelo utilizador
0 - Terminar o programa
------------------------------------------------
Escolha uma opcao: 
--- Resumo Estatistico e Classificacao ---
Porto: 12 C - Ameno
Lisboa: 24 C - Ameno
Faro: 31 C - Quente
Chaves: 40 C - Quente
Temperatura minima: 12 C (Porto)
Temperatura maxima: 40 C (Chaves)
Soma das temperaturas: 107
Media inteira (soma >> 2): 26 C

---------------- MENU PRINCIPAL ----------------
1 - Registar ou substituir as quatro temperaturas
2 - Apresentar resumo estatistico e classificacao
3 - Apresentar histograma textual
4 - Codificar e descodificar as temperaturas (32 bits)
5 - Analisar alertas para um limiar indicado pelo utilizador
0 - Terminar o programa
------------------------------------------------
Escolha uma opcao: 
--- Codificacao Compacta (32 bits) ---
Palavra W (Hex): 0x0C181F28
Palavra W (Bin): 00001100 00011000 00011111 00101000
Valores descodificados de W:
Porto: 12 C
Lisboa: 24 C
Faro: 31 C
Chaves: 40 C
Verificacao: Os valores descodificados coincidem com os originais.

---------------- MENU PRINCIPAL ----------------
1 - Registar ou substituir as quatro temperaturas
2 - Apresentar resumo estatistico e classificacao
3 - Apresentar histograma textual
4 - Codificar e descodificar as temperaturas (32 bits)
5 - Analisar alertas para um limiar indicado pelo utilizador
0 - Terminar o programa
------------------------------------------------
Escolha uma opcao: 
--- Histograma Textual (cada * = 2 C) ---
Porto - 12 ******
Lisboa - 24 ************
Faro - 31 ***************
Chaves - 40 ********************

---------------- MENU PRINCIPAL ----------------
1 - Registar ou substituir as quatro temperaturas
2 - Apresentar resumo estatistico e classificacao
3 - Apresentar histograma textual
4 - Codificar e descodificar as temperaturas (32 bits)
5 - Analisar alertas para um limiar indicado pelo utilizador
0 - Terminar o programa
------------------------------------------------
Escolha uma opcao: 
--- Analise de Alertas ---
Introduza o limiar L (0 a 40): Mascara de alertas (Porto..Chaves): 0011
Cidades com alerta: Faro, Chaves
Total de alertas ativos: 2

---------------- MENU PRINCIPAL ----------------
1 - Registar ou substituir as quatro temperaturas
2 - Apresentar resumo estatistico e classificacao
3 - Apresentar histograma textual
4 - Codificar e descodificar as temperaturas (32 bits)
5 - Analisar alertas para um limiar indicado pelo utilizador
0 - Terminar o programa
------------------------------------------------
Escolha uma opcao: 
--- Resumo Estatistico e Classificacao ---
Porto: 12 C - Ameno
Lisboa: 24 C - Ameno
Faro: 31 C - Quente
Chaves: 40 C - Quente
Temperatura minima: 12 C (Porto)
Temperatura maxima: 40 C (Chaves)
Soma das temperaturas: 107
Media inteira (soma >> 2): 26 C

---------------- MENU PRINCIPAL ----------------
1 - Registar ou substituir as quatro temperaturas
2 - Apresentar resumo estatistico e classificacao
3 - Apresentar histograma textual
4 - Codificar e descodificar as temperaturas (32 bits)
5 - Analisar alertas para um limiar indicado pelo utilizador
0 - Terminar o programa
------------------------------------------------
Escolha uma opcao: 
Programa terminado. Obrigado!
```
