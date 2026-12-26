"""Gera os guias em PDF (docs/guias/*.pdf) a partir de docs/como-instalar.md e
docs/como-desinstalar.md, na identidade do Terminimal. Os PDFs vão no ZIP da release.

Precisa do Python 3 com o pacote markdown (pip install markdown) e do Chrome ou do Edge.
A fonte é a Geist, se GEIST_DIR apontar para uma pasta com os .ttf dela (pacote geist do npm);
sem ela, o PDF sai com a fonte do sistema.

Uso, na raiz do repositório: python .github/scripts/guias_pdf.py
"""

from __future__ import annotations

import html
import os
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

import markdown

RAIZ = Path(__file__).resolve().parents[2]
GUIAS = [
    ("docs/como-instalar.md", "docs/guias/como-instalar.pdf",
     "Guia de instalação · Para desinstalar, veja o guia Como desinstalar."),
    ("docs/como-desinstalar.md", "docs/guias/como-desinstalar.pdf",
     "Guia de desinstalação · Para instalar de novo, veja o guia Como instalar."),
]


def versao() -> str:
    texto = (RAIZ / "scripts/lib/terminimal.ps1").read_text(encoding="utf-8-sig")
    achado = re.search(r"function Get-TerminimalVersao \{ return '([^']+)' \}", texto)
    if not achado:
        sys.exit("Get-TerminimalVersao não encontrada em scripts/lib/terminimal.ps1.")
    return achado.group(1)


def navegador() -> str:
    candidatos = [os.environ.get("NAVEGADOR", ""), "msedge", "chrome", "google-chrome", "chromium",
                  r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe",
                  r"C:\Program Files\Google\Chrome\Application\chrome.exe"]
    for c in candidatos:
        if c and (shutil.which(c) or Path(c).is_file()):
            return shutil.which(c) or c
    sys.exit("Chrome ou Edge não encontrado. Defina NAVEGADOR com o caminho do executável.")


def fontes() -> str:
    pasta = os.environ.get("GEIST_DIR")
    if not pasta:
        return ""
    regras = []
    for nome, familia, peso in (("Geist-Regular.ttf", "Geist", 400), ("Geist-Medium.ttf", "Geist", 500),
                                ("Geist-SemiBold.ttf", "Geist", 600), ("Geist-Bold.ttf", "Geist", 700),
                                ("GeistMono-Regular.ttf", "Geist Mono", 400)):
        achados = list(Path(pasta).rglob(nome))
        if achados:
            regras.append(f"@font-face {{ font-family: '{familia}'; src: url('{achados[0].as_uri()}'); font-weight: {peso}; }}")
    return "\n".join(regras)


CSS = """
@page { size: A4; margin: 18mm; }
* { box-sizing: border-box; }
html { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body { font-family: 'Geist', 'Segoe UI', system-ui, sans-serif; font-size: 11pt; line-height: 1.5; color: #1C1C1E; margin: 0; }
.topo { display: flex; align-items: center; justify-content: space-between; border-bottom: 1px solid #D1D1D6; padding-bottom: 8pt; margin-bottom: 18pt; }
.topo svg { height: 22pt; width: auto; }
.topo span { font-size: 9pt; color: #636366; }
h1 { font-size: 22pt; font-weight: 700; margin: 0 0 6pt; letter-spacing: -0.3pt; }
h1 + p { font-size: 12pt; color: #3A3A3C; margin-top: 0; }
h2 { font-size: 14pt; font-weight: 600; margin: 20pt 0 6pt; break-after: avoid; page-break-after: avoid; }
h2::before { content: ''; display: block; width: 44pt; border-top: 3px solid #FFD60A; margin-bottom: 7pt; }
h2 + p, h2 + ol, h2 + ul, h2 + table { break-before: avoid; page-break-before: avoid; }
p, li { margin: 4pt 0; }
ol, ul { padding-left: 18pt; margin: 4pt 0; }
strong { font-weight: 600; }
a { color: #1C1C1E; }
code { font-family: 'Geist Mono', Consolas, monospace; font-size: 9.5pt; background: #F2F2F7; padding: 0 3pt; border-radius: 3pt; }
pre { font-family: 'Geist Mono', Consolas, monospace; font-size: 9pt; line-height: 1.45; background: #1C1C1E; color: #E5E5EA; padding: 8pt 10pt; border-radius: 5pt; break-inside: avoid; white-space: pre-wrap; }
pre code { background: none; padding: 0; color: inherit; font-size: inherit; }
table { width: 100%; border-collapse: collapse; font-size: 10pt; margin: 6pt 0; }
th { text-align: left; font-weight: 600; background: #F2F2F7; }
th, td { border: 1px solid #D1D1D6; padding: 5pt 7pt; vertical-align: top; }
tr { break-inside: avoid; }
.rodape { margin-top: 22pt; font-size: 8.5pt; color: #8E8E93; border-top: 1px solid #E5E5EA; padding-top: 6pt; }
"""


def preparar(texto: str) -> str:
    # Blocos de código dentro de itens de lista: o Python-Markdown não lê ``` recuado, então eles
    # viram blocos de código por recuo (8 espaços = item da lista + código).
    def recuo(m: re.Match[str]) -> str:
        linhas = [linha[4:] for linha in m.group(1).split("\n")]
        return "\n" + "\n".join("        " + linha for linha in linhas) + "\n"

    texto = re.sub(r"\n    ```\n(.*?)\n    ```\n", recuo, texto, flags=re.S)
    # Item de lista logo depois de um parágrafo recuado: o Python-Markdown precisa de linha em branco.
    return re.sub(r"(?m)^(    \S.*)\n(\d+\. )", r"\1\n\n\2", texto)


def main() -> None:
    v = versao()
    exe = navegador()
    logo = (RAIZ / "docs/marca/assinatura-fundo-claro.svg").read_text(encoding="utf-8")
    estilo = fontes() + CSS
    for origem, destino, rodape in GUIAS:
        texto = (RAIZ / origem).read_text(encoding="utf-8")
        titulo = texto.splitlines()[0].lstrip("# ").strip()  # o nome que o leitor de PDF mostra na aba
        corpo = markdown.markdown(preparar(texto), extensions=["tables", "fenced_code", "sane_lists"])
        pagina = (f'<!DOCTYPE html><html lang="pt-BR"><head><meta charset="utf-8"><title>{html.escape(titulo)}</title><style>{estilo}</style></head>'
                  f'<body><div class="topo">{logo}<span>versão {v}</span></div>{corpo}'
                  f'<div class="rodape">{html.escape(f"Terminimal {v} · {rodape}")}</div></body></html>')
        saida = RAIZ / destino
        saida.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory() as pasta:
            arquivo = Path(pasta) / "guia.html"
            arquivo.write_text(pagina, encoding="utf-8")
            subprocess.run([exe, "--headless=new", "--no-sandbox", "--disable-gpu", "--no-pdf-header-footer",
                            "--allow-file-access-from-files", f"--print-to-pdf={saida}", arquivo.as_uri()],
                           check=True, capture_output=True)
        print(f"{destino} ({saida.stat().st_size // 1024} KB)")


if __name__ == "__main__":
    main()
