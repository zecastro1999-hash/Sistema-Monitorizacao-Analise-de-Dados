#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
Bateria Automatizada de Testes no MARS 4.5 para Grupo_5_programa.asm (T01-T17)
Executa o programa MIPS via CLI (`java -jar Mars4_5.jar nc sm Grupo_5_programa.asm`),
valida automaticamente cada caso de teste e guarda os resultados em JSON e TXT.
"""

import json
import os
import subprocess
import sys
from pathlib import Path
from typing import Callable, Dict, List, Tuple

BASE_DIR = Path(__file__).resolve().parent
ASM_FILE = BASE_DIR / "Grupo_5_programa.asm"
DEFAULT_MARS_CANDIDATES = [
    BASE_DIR / "Mars4_5.jar",
    Path.home() / "Downloads" / "Mars4_5.jar",
]


def find_mars_jar() -> Path:
    env_mars = os.environ.get("MARS_JAR")
    if env_mars and Path(env_mars).is_file():
        return Path(env_mars)
    for candidate in DEFAULT_MARS_CANDIDATES:
        if candidate.is_file():
            return candidate
    raise FileNotFoundError(
        "Mars4_5.jar nao encontrado. Defina MARS_JAR ou coloque Mars4_5.jar na pasta."
    )


def run_mars(mars_jar: Path, asm_path: Path, stdin_lines: List[str]) -> Tuple[int, str, str]:
    stdin_payload = "\n".join(stdin_lines) + "\n"
    proc = subprocess.run(
        ["java", "-jar", str(mars_jar), "nc", "sm", str(asm_path)],
        input=stdin_payload,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        cwd=str(asm_path.parent),
        timeout=20,
    )
    stdout = proc.stdout.replace("\r\n", "\n")
    stderr = proc.stderr.replace("\r\n", "\n")
    return proc.returncode, stdout, stderr


def extract_clean_observation(stdout: str) -> str:
    """Extrai as linhas de output funcional sem repetir o bloco visual do menu."""
    menu_Noise = {
        "---------------- MENU PRINCIPAL ----------------",
        "1 - Registar ou substituir as quatro temperaturas",
        "2 - Apresentar resumo estatistico e classificacao",
        "3 - Apresentar histograma textual",
        "4 - Codificar e descodificar as temperaturas (32 bits)",
        "5 - Analisar alertas para um limiar indicado pelo utilizador",
        "0 - Terminar o programa",
        "------------------------------------------------",
    }
    kept: List[str] = []
    for raw_line in stdout.splitlines():
        line = raw_line.strip()
        if not line or line in menu_Noise:
            continue
        if line.startswith("Escolha uma opcao:"):
            rest = line[len("Escolha uma opcao:") :].strip()
            if not rest:
                continue
            line = rest
        # Limpar prompts colados na mesma linha quando stdin nao faz echo de newline
        for prompt in (
            "Temperatura do Porto: Temperatura de Lisboa: Temperatura de Faro: Temperatura de Chaves: ",
            "Introduza o limiar L (0 a 40): ",
        ):
            if line.startswith(prompt):
                line = line[len(prompt) :].strip()
        if line:
            kept.append(line)
    return "\n".join(kept)


def build_test_cases() -> List[Dict]:
    return [
        {
            "id": "T01",
            "modulo": "M1",
            "responsavel": "José Castro",
            "situacao": "Abrir opção 2 antes da opção 1 (sem dados registados)",
            "inputs": ["2", "0"],
            "input_desc": "2 -> 0",
            "esperado": 'Mensagem "Ainda nao existem dados registados." e regresso ao menu.',
            "validator": lambda out: (
                out.count("Ainda nao existem dados registados.") == 1
                and "Programa terminado. Obrigado!" in out
            ),
        },
        {
            "id": "T02",
            "modulo": "M1",
            "responsavel": "José Castro",
            "situacao": "Abrir opções 3, 4 e 5 antes de registar temperaturas",
            "inputs": ["3", "4", "5", "0"],
            "input_desc": "3 -> 4 -> 5 -> 0",
            "esperado": 'Mensagem "Ainda nao existem dados registados." apresentada nas 3 opções (3, 4 e 5).',
            "validator": lambda out: (
                out.count("Ainda nao existem dados registados.") == 3
                and "Programa terminado. Obrigado!" in out
            ),
        },
        {
            "id": "T03",
            "modulo": "M1",
            "responsavel": "José Castro",
            "situacao": "Introduzir opção de menu inválida (9)",
            "inputs": ["9", "0"],
            "input_desc": "9 -> 0",
            "esperado": 'Rejeição com "[Erro] Opcao desconhecida. Tenta novamente." e regresso ao menu.',
            "validator": lambda out: (
                "[Erro] Opcao desconhecida. Tenta novamente." in out
                and "Programa terminado. Obrigado!" in out
            ),
        },
        {
            "id": "T04",
            "modulo": "M1",
            "responsavel": "José Castro",
            "situacao": "Registar 12, 24, 31, 40; tentar registar -1 numa cidade (-1, 20, 20, 20); confirmar estado com opção 2",
            "inputs": ["1", "12", "24", "31", "40", "1", "-1", "20", "20", "20", "2", "0"],
            "input_desc": "1 (12, 24, 31, 40) -> 1 (-1, 20, 20, 20) -> 2 -> 0",
            "esperado": "Rejeição por valor fora de [0, 40]; dados anteriores (12, 24, 31, 40; Soma=107; Média=26) mantidos.",
            "validator": lambda out: (
                "[Erro] Valor fora de [0, 40]. Operacao anulada; dados anteriores mantidos." in out
                and "Porto: 12 C - Ameno" in out
                and "Lisboa: 24 C - Ameno" in out
                and "Faro: 31 C - Quente" in out
                and "Chaves: 40 C - Quente" in out
                and "Soma das temperaturas: 107" in out
            ),
        },
        {
            "id": "T05",
            "modulo": "M1",
            "responsavel": "José Castro",
            "situacao": "Registar 12, 24, 31, 40; tentar registar 41 numa cidade (10, 41, 20, 30); confirmar estado com opção 2",
            "inputs": ["1", "12", "24", "31", "40", "1", "10", "41", "20", "30", "2", "0"],
            "input_desc": "1 (12, 24, 31, 40) -> 1 (10, 41, 20, 30) -> 2 -> 0",
            "esperado": "Rejeição por valor fora de [0, 40]; dados anteriores (12, 24, 31, 40; Soma=107; Média=26) conservados.",
            "validator": lambda out: (
                "[Erro] Valor fora de [0, 40]. Operacao anulada; dados anteriores mantidos." in out
                and "Porto: 12 C - Ameno" in out
                and "Lisboa: 24 C - Ameno" in out
                and "Faro: 31 C - Quente" in out
                and "Chaves: 40 C - Quente" in out
                and "Soma das temperaturas: 107" in out
            ),
        },
        {
            "id": "T06",
            "modulo": "M1/M2/M3",
            "responsavel": "José Castro, Lana Dias, Libonina Nawa",
            "situacao": "Registar 0, 0, 0, 0 e executar resumo estatístico (opção 2) e histograma (opção 3)",
            "inputs": ["1", "0", "0", "0", "0", "2", "3", "0"],
            "input_desc": "1 (0, 0, 0, 0) -> 2 -> 3 -> 0",
            "esperado": "Todas Frio; Mín=0 C (Porto); Máx=0 C (Porto); Soma=0; Média=0 C; 4 barras vazias sem asteriscos.",
            "validator": lambda out: (
                "Porto: 0 C - Frio" in out
                and "Temperatura minima: 0 C (Porto)" in out
                and "Temperatura maxima: 0 C (Porto)" in out
                and "Soma das temperaturas: 0" in out
                and "Media inteira (soma >> 2): 0 C" in out
                and "Porto - 0\nLisboa - 0\nFaro - 0\nChaves - 0\n" in out
            ),
        },
        {
            "id": "T07",
            "modulo": "M2",
            "responsavel": "Lana Dias",
            "situacao": "Resumo estatístico e classificação para valores de referência (12, 24, 31, 40)",
            "inputs": ["1", "12", "24", "31", "40", "2", "0"],
            "input_desc": "1 (12, 24, 31, 40) -> 2 -> 0",
            "esperado": "Ameno, Ameno, Quente, Quente; Mín=12 C (Porto); Máx=40 C (Chaves); Soma=107; Média=26 C.",
            "validator": lambda out: (
                "Porto: 12 C - Ameno" in out
                and "Lisboa: 24 C - Ameno" in out
                and "Faro: 31 C - Quente" in out
                and "Chaves: 40 C - Quente" in out
                and "Temperatura minima: 12 C (Porto)" in out
                and "Temperatura maxima: 40 C (Chaves)" in out
                and "Soma das temperaturas: 107" in out
                and "Media inteira (soma >> 2): 26 C" in out
            ),
        },
        {
            "id": "T08",
            "modulo": "M3",
            "responsavel": "Libonina Nawa",
            "situacao": "Histograma textual para valores de referência (12, 24, 31, 40)",
            "inputs": ["1", "12", "24", "31", "40", "3", "0"],
            "input_desc": "1 (12, 24, 31, 40) -> 3 -> 0",
            "esperado": "Barras com 6, 12, 15 e 20 asteriscos respetivamente.",
            "validator": lambda out: (
                f"Porto - 12 {'*' * 6}\n" in out
                and f"Lisboa - 24 {'*' * 12}\n" in out
                and f"Faro - 31 {'*' * 15}\n" in out
                and f"Chaves - 40 {'*' * 20}\n" in out
            ),
        },
        {
            "id": "T09",
            "modulo": "M4",
            "responsavel": "Santiago Fonseca",
            "situacao": "Codificação hexadecimal em 32 bits e descodificação de 12, 24, 31, 40",
            "inputs": ["1", "12", "24", "31", "40", "4", "0"],
            "input_desc": "1 (12, 24, 31, 40) -> 4 -> 0",
            "esperado": "Palavra W (Hex): 0x0C181F28; valores descodificados 12, 24, 31, 40; confirmação de coincidência.",
            "validator": lambda out: (
                "Palavra W (Hex): 0x0C181F28\n" in out
                and "Porto: 12 C\nLisboa: 24 C\nFaro: 31 C\nChaves: 40 C\n" in out
                and "Verificacao: Os valores descodificados coincidem com os originais." in out
            ),
        },
        {
            "id": "T10",
            "modulo": "M4",
            "responsavel": "Santiago Fonseca",
            "situacao": "Representação binária de 32 bits (4 grupos de 8 bits) para 12, 24, 31, 40",
            "inputs": ["1", "12", "24", "31", "40", "4", "0"],
            "input_desc": "1 (12, 24, 31, 40) -> 4 -> 0",
            "esperado": "Palavra W (Bin): 00001100 00011000 00011111 00101000 (sem espaço extra no fim).",
            "validator": lambda out: (
                "Palavra W (Bin): 00001100 00011000 00011111 00101000\n" in out
            ),
        },
        {
            "id": "T11",
            "modulo": "M5",
            "responsavel": "Manuel Taboada",
            "situacao": "Análise de alertas com valores T07 (12, 24, 31, 40) e limiar L = 25",
            "inputs": ["1", "12", "24", "31", "40", "5", "25", "0"],
            "input_desc": "1 (12, 24, 31, 40) -> 5 (L=25) -> 0",
            "esperado": "Máscara 0011; Cidades com alerta: Faro, Chaves; Total de alertas ativos: 2.",
            "validator": lambda out: (
                "Mascara de alertas (Porto..Chaves): 0011\n" in out
                and "Cidades com alerta: Faro, Chaves\n" in out
                and "Total de alertas ativos: 2\n" in out
            ),
        },
        {
            "id": "T12",
            "modulo": "M5",
            "responsavel": "Manuel Taboada",
            "situacao": "Análise de alertas com valores T07 e limiar inválido L = 41 + confirmação de estado",
            "inputs": ["1", "12", "24", "31", "40", "5", "41", "2", "0"],
            "input_desc": "1 (12, 24, 31, 40) -> 5 (L=41) -> 2 -> 0",
            "esperado": "Limiar rejeitado ([Erro] Limiar fora de [0, 40]); temperaturas 12, 24, 31, 40 preservadas.",
            "validator": lambda out: (
                "[Erro] Limiar fora de [0, 40]. Operacao rejeitada." in out
                and "Soma das temperaturas: 107" in out
                and "Media inteira (soma >> 2): 26 C" in out
            ),
        },
        {
            "id": "T13",
            "modulo": "Integração",
            "responsavel": "Grupo 5",
            "situacao": "Substituir registo (12, 24, 31, 40 -> 5, 15, 25, 35) e validar opções 2, 3, 4 e 5 (L=20)",
            "inputs": [
                "1", "12", "24", "31", "40",
                "1", "5", "15", "25", "35",
                "2", "3", "4", "5", "20", "0",
            ],
            "input_desc": "1 (12,24,31,40) -> 1 (5,15,25,35) -> 2 -> 3 -> 4 -> 5 (L=20) -> 0",
            "esperado": "Soma=80, Média=20 C; barras 2, 7, 12, 17; Hex 0x050F1923; Alertas 0011 (Faro, Chaves; Total=2).",
            "validator": lambda out: (
                "Soma das temperaturas: 80" in out
                and "Media inteira (soma >> 2): 20 C" in out
                and f"Porto - 5 {'*' * 2}\n" in out
                and f"Chaves - 35 {'*' * 17}\n" in out
                and "Palavra W (Hex): 0x050F1923\n" in out
                and "Mascara de alertas (Porto..Chaves): 0011\n" in out
                and "Cidades com alerta: Faro, Chaves\n" in out
            ),
        },
        {
            "id": "T14",
            "modulo": "Integração",
            "responsavel": "Grupo 5",
            "situacao": "Execução contínua na mesma sessão: 1 (12,24,31,40) -> 2 -> 4 -> 3 -> 5 (L=25) -> 2 -> 0",
            "inputs": ["1", "12", "24", "31", "40", "2", "4", "3", "5", "25", "2", "0"],
            "input_desc": "1 (12,24,31,40) -> 2 -> 4 -> 3 -> 5 (L=25) -> 2 -> 0",
            "esperado": "Sem perda de estado em $t0-$t4 (resumo idêntico no início e fim), todos os módulos corretos e saída limpa.",
            "validator": lambda out: (
                out.count("Soma das temperaturas: 107") == 2
                and out.count("Media inteira (soma >> 2): 26 C") == 2
                and "Palavra W (Hex): 0x0C181F28\n" in out
                and f"Chaves - 40 {'*' * 20}\n" in out
                and "Mascara de alertas (Porto..Chaves): 0011\n" in out
                and "Programa terminado. Obrigado!" in out
            ),
        },
        {
            "id": "T15",
            "modulo": "M2",
            "responsavel": "Lana Dias",
            "situacao": "Empate total nas quatro cidades (20, 20, 20, 20) — regra de desempate",
            "inputs": ["1", "20", "20", "20", "20", "2", "0"],
            "input_desc": "1 (20, 20, 20, 20) -> 2 -> 0",
            "esperado": "Prevalece a 1.ª cidade na ordem fixa: Mín=20 C (Porto) e Máx=20 C (Porto); Soma=80; Média=20 C.",
            "validator": lambda out: (
                "Temperatura minima: 20 C (Porto)" in out
                and "Temperatura maxima: 20 C (Porto)" in out
                and "Soma das temperaturas: 80" in out
                and "Media inteira (soma >> 2): 20 C" in out
            ),
        },
        {
            "id": "T16",
            "modulo": "M2/M3",
            "responsavel": "Lana Dias, Libonina Nawa",
            "situacao": "Fronteiras de classificação e divisão inteira por 2 com 1 °C (1, 9, 10, 25)",
            "inputs": ["1", "1", "9", "10", "25", "2", "3", "0"],
            "input_desc": "1 (1, 9, 10, 25) -> 2 -> 3 -> 0",
            "esperado": "Classificações: Frio, Frio, Ameno, Quente; Histograma com 0, 4, 5 e 12 asteriscos.",
            "validator": lambda out: (
                "Porto: 1 C - Frio" in out
                and "Lisboa: 9 C - Frio" in out
                and "Faro: 10 C - Ameno" in out
                and "Chaves: 25 C - Quente" in out
                and "Porto - 1\n" in out
                and f"Lisboa - 9 {'*' * 4}\n" in out
                and f"Faro - 10 {'*' * 5}\n" in out
                and f"Chaves - 25 {'*' * 12}\n" in out
            ),
        },
        {
            "id": "T17",
            "modulo": "M5",
            "responsavel": "Manuel Taboada",
            "situacao": "Extremos de alertas com 10, 15, 20, 25: zero alertas (L=30) e todas em alerta (L=10)",
            "inputs": ["1", "10", "15", "20", "25", "5", "30", "5", "10", "0"],
            "input_desc": "1 (10, 15, 20, 25) -> 5 (L=30) -> 5 (L=10) -> 0",
            "esperado": "L=30 -> Máscara 0000, Nenhuma, Total 0; L=10 -> Máscara 1111, Porto, Lisboa, Faro, Chaves, Total 4.",
            "validator": lambda out: (
                "Mascara de alertas (Porto..Chaves): 0000\nCidades com alerta: Nenhuma\nTotal de alertas ativos: 0\n" in out
                and "Mascara de alertas (Porto..Chaves): 1111\nCidades com alerta: Porto, Lisboa, Faro, Chaves\nTotal de alertas ativos: 4\n" in out
            ),
        },
    ]


def main() -> int:
    mars_jar = find_mars_jar()
    if not ASM_FILE.is_file():
        print(f"[ERRO] Ficheiro ASM nao encontrado: {ASM_FILE}", file=sys.stderr)
        return 1

    tests = build_test_cases()
    results = []
    log_chunks = []

    passed_count = 0
    for tc in tests:
        ret, stdout, stderr = run_mars(mars_jar, ASM_FILE, tc["inputs"])
        ok = (ret == 0) and (not stderr.strip()) and bool(tc["validator"](stdout))
        status = "PASSOU" if ok else "FALHOU"
        if ok:
            passed_count += 1

        clean_obs = extract_clean_observation(stdout)
        results.append(
            {
                "id": tc["id"],
                "modulo": tc["modulo"],
                "situacao": tc["situacao"],
                "input_desc": tc["input_desc"],
                "inputs": tc["inputs"],
                "esperado": tc["esperado"],
                "observado": clean_obs,
                "stdout_raw": stdout,
                "stderr_raw": stderr,
                "returncode": ret,
                "resultado": status,
                "responsavel": tc["responsavel"],
            }
        )

        header = (
            f"{'=' * 80}\n"
            f"[{tc['id']}] ({tc['modulo']}) {tc['situacao']}\n"
            f"Responsavel : {tc['responsavel']}\n"
            f"Inputs      : {tc['input_desc']}\n"
            f"Esperado    : {tc['esperado']}\n"
            f"Resultado   : {status} (exit={ret})\n"
            f"{'-' * 80}\n"
        )
        body = stdout
        if stderr.strip():
            body += f"\n[STDERR]\n{stderr}"
        log_chunks.append(header + body + "\n")
        print(f"{tc['id']} [{tc['modulo']:10s}] -> {status}")

    logs_path = BASE_DIR / "logs_testes_mars.txt"
    logs_path.write_text("\n".join(log_chunks), encoding="utf-8")

    print(f"\nResumo: {passed_count}/{len(tests)} testes aprovados.")
    print(f"Logs brutos gravados em: {logs_path}")
    return 0 if passed_count == len(tests) else 1


if __name__ == "__main__":
    sys.exit(main())
