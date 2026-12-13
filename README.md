# Sistema de Monitorização e Análise de Dados (Assembly MIPS)

Aplicação interativa desenvolvida em **Assembly MIPS (32 bits)** para o simulador **MARS 4.5**, no âmbito da unidade curricular de **Arquitetura e Organização de Computadores (AOC)** — Licenciatura em Engenharia Informática (1.º Ano, 2026/2027).

O programa implementa um sistema completo de monitorização meteorológica para quatro cidades fixas (**Porto, Lisboa, Faro e Chaves**), operando sobre temperaturas inteiras no intervalo `[0, 40] °C` e gerindo todo o estado exclusivamente através de registos do processador, sem recurso a memória dinâmica ou pilha (`$sp`).

---

## Funcionalidades (Módulos)

| Opção | Módulo | Descrição |
| :---: | :--- | :--- |
| **1** | **M1 — Registo Transacional** | Lê as 4 temperaturas pela ordem fixa e valida o intervalo `[0, 40]`. Aplica lógica atómica (*tudo ou nada*): os dados anteriores só são substituídos se todas as entradas forem válidas. |
| **2** | **M2 — Estatísticas e Classificação** | Lista cada cidade com classificação térmica (`Frio` 0–9 °C, `Ameno` 10–24 °C, `Quente` 25–40 °C), determina mínimo e máximo (desempate pela 1.ª cidade), calcula a soma e a média inteira por defeito (`soma >> 2`). |
| **3** | **M3 — Histograma Textual** | Gera dinamicamente barras de asteriscos (`*`) através de ciclos, onde cada `*` corresponde a `2 °C` completos (`temperatura >> 1`). |
| **4** | **M4 — Codificação Compacta (32 bits)** | Empacota as 4 temperaturas numa palavra `W` de 32 bits (`4 × 8 bits`) com `sll` e `or`, imprime `W` em hexadecimal e binário (sem `syscall 34/35`), descodifica com `srl` + `andi 0xFF` e verifica a integridade face aos originais. |
| **5** | **M5 — Alertas Configuráveis** | Lê um limiar `L` em `[0, 40]`, constrói uma máscara binária de 4 bits (`Porto..Chaves`) com `ori`, imprime os 4 dígitos binários, lista as cidades em alerta e apresenta o total de alertas ativos. |
| **0** | **Encerramento** | Termina a execução de forma limpa através da `syscall 10` (`exit`). |

---

## Arquitetura de Registos

Para garantir a persistência dos dados entre operações do menu, o projeto segue uma convenção estrita de utilização dos registos:

| Registos | Categoria | Função |
| :--- | :--- | :--- |
| `$t0` – `$t3` | **Persistentes (Dados)** | Temperaturas válidas de **Porto** (`$t0`), **Lisboa** (`$t1`), **Faro** (`$t2`) e **Chaves** (`$t3`). |
| `$t4` | **Persistente (Estado)** | Flag booleana (`0` = sem dados registados; `1` = dados válidos). Bloqueia o acesso prematuro às opções `2`–`5`. |
| `$t5` – `$t9` | **Temporários** | Registos de rascunho reutilizados livremente no interior de cada módulo (leituras provisórias, contadores, máscaras e flags locais). |
| `$a0`, `$v0` | **Syscalls** | Passagem de argumentos, seleção de serviço e valor de retorno. Apenas são usadas as syscalls `1` (`print_int`), `4` (`print_string`), `5` (`read_int`) e `10` (`exit`). |

---

## Como Executar

### Pré-requisitos
* **Java Runtime Environment (JRE)** instalado.
* **MARS 4.5** (*MIPS Assembler and Runtime Simulator*).

### Passos
1. Abrir o simulador **MARS 4.5**.
2. Aceder a `File -> Open...` e selecionar o ficheiro `Grupo_5_programa.asm`.
3. Compilar o código com **F3** (*Run -> Assemble*).
4. Executar o programa com **F5** (*Run -> Go*) — ou passo a passo com **F7** (*Step*) para acompanhar a evolução dos registos no painel `Registers` (recomendado ativar `Settings -> Values displayed in decimal`).

---

## Exemplo de Execução

```text
Escolha uma opcao: 1
Temperatura do Porto: 10
Temperatura de Lisboa: 20
Temperatura de Faro: 30
Temperatura de Chaves: 40
Temperaturas registadas com sucesso!

Escolha uma opcao: 4
--- Codificacao Compacta (32 bits) ---
Palavra W (Hex): 0x0A141E28
Palavra W (Bin): 00001010 00010100 00011110 00101000
Valores descodificados de W:
Porto: 10 C
Lisboa: 20 C
Faro: 30 C
Chaves: 40 C
Verificacao: Os valores descodificados coincidem com os originais.
```

---

## Estrutura do Repositório

```text
.
├── Grupo_5_programa.asm          # Código-fonte principal (ficheiro único executável no MARS)
├── Relatorio/                    # Relatório coletivo, fluxogramas, tabela de testes e evidências
└── README.md                     # Documentação do repositório
```

---

## Autores — Grupo 5

| N.º | Nome | Módulo / Responsabilidade |
| :--- | :--- | :--- |
| **55783** | José Pedro Felício de Moura e Castro | Módulo 1 (Menu, Estado e Registo Transacional) + Integração/Testes |
| **54898** | Lana Pereira Dias | Módulo 2 (Resumo Estatístico e Classificação) |
| **55081** | Libonina Ebenezer Nawa | Módulo 3 (Histograma Textual) |
| **56392** | Santiago Resende da Fonseca | Módulo 4 (Codificação e Descodificação 32 bits) |
| **55349** | Manuel Carvalho Ferreira Silva Taboada | Módulo 5 (Alertas Configuráveis) |

---

## Limitações Conhecidas

* Apenas são suportadas temperaturas inteiras no intervalo `[0, 40] °C` (sem vírgula flutuante nem valores negativos).
* A introdução de caracteres não numéricos numa leitura (`syscall 5`) gera uma exceção no simulador MARS.
* Os dados residem exclusivamente nos registos do CPU durante a sessão ativa, perdendo-se ao encerrar o simulador.
