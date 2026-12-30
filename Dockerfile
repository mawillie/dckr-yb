# STAGE UM
FROM ghcr.io/astral-sh/uv:0.11.25-trixie-slim AS builder

# UV_COMPILE: Quando buildar, vai gerar o PyCache, acelerando o start up da aplicação
# entretanto, cria uma imagem um pouco maior, com um tempo a mais para a criação.
# UV_LINK: Impede que o UV trabalhe em formato de link, por exemplo, instalando 
# bibliotecas em uma pasta do SO e linke o conteúdo para dentro do container.
# Entretanto, se nós copiarmos um link no STAGE final, isso nos causaria problemas.
# UV_PYTHON_PREFERENCE: Impede que o UV utilize a versão do Python de outros lugares 
# que não o próprio container.  
# UV_NO_DEV: Não aplica as dependências de desenvolvimento.
# UV_PYTHON_INSTALL_DIR: Especifica a instalação do Python para que seja possível copiar
# a instalação do Python para o próximo estágio.
ENV UV_COMPILE_BYTECODE=1 \
  UV_LINK_MODE=copy \
  UV_PYTHON_PREFERENCE=only-managed \
  UV_NO_DEV=1 \
  UV_PYTHON_INSTALL_DIR=/python

# O QUE ISSO FAZ PASSO A PASSO?
RUN apt-get update \
  && apt-get install -y --no-install-recommends build-essential \
  && apt-get clean \
  && rm -rf /var/lib/apt/lists/* ;

RUN uv python install 3.13.5 ;

WORKDIR /app

# O QUE ISSO FAZ PASSO A PASSO E PQ?
# --mount=type=cache: Cria uma camada de cache para builds no docker, mas não salva
# nada dentro do container.
# --mount=type=bind: Copia os arquivos, realiza o uv sync e então exclui os arquivos, 
# também não salvando nada dentro do container.
# QUAL A DIFERENÇA ENTRE uv sync --frozen e --locked
# --no-install-project: Indica para instalar apenas as dependências e gerar o .venv,
# mas não inicia o projeto em si.
RUN --mount=type=cache,target=/root/.cache/uv \
  --mount=type=bind,source=uv.lock,target=uv.lock \
  --mount=type=bind,source=pyprojecwt.toml,target=pyproject.toml \
  uv sync --frozen --no-install-project ;

COPY . /app

RUN --mount=type=cache,target=/root/.cache/uv \
  uv sync --frozen ;

