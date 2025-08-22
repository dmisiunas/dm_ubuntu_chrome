FROM ubuntu:24.04

ARG CHROME_VERSION=stable

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        wget ca-certificates gnupg curl \
        python3 python3-venv python3-pip python3-tk python3-dev \
        xvfb tini \
        fonts-liberation fonts-noto-color-emoji \
    && wget -qO- https://dl-ssl.google.com/linux/linux_signing_key.pub \
        | gpg --dearmor > /usr/share/keyrings/google-linux-signing-keyring.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/google-linux-signing-keyring.gpg] http://dl.google.com/linux/chrome/deb/ ${CHROME_VERSION} main" \
        > /etc/apt/sources.list.d/google.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends google-chrome-${CHROME_VERSION} \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m -u 10001 appuser

FROM ubuntu:24.04 AS builder

WORKDIR /app

RUN apt-get update && apt-get install -y python3-venv python3-pip && rm -rf /var/lib/apt/lists/*
COPY app/requirements.txt .
RUN python3 -m venv /opt/venv \
    && /opt/venv/bin/pip install --upgrade pip \
    && /opt/venv/bin/pip install --no-cache-dir -r requirements.txt \
    && /opt/venv/bin/seleniumbase get uc_driver stable \
    && /opt/venv/bin/seleniumbase get chromedriver stable

FROM ubuntu:24.04

COPY --from=builder /opt/venv /opt/venv
COPY --from=builder /app /app

FROM ubuntu:24.04

ARG CHROME_VERSION=stable

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        wget ca-certificates gnupg curl \
        python3 python3-venv python3-pip python3-tk python3-dev \
        xvfb tini \
        fonts-liberation fonts-noto-color-emoji \
    && wget -qO- https://dl-ssl.google.com/linux/linux_signing_key.pub \
        | gpg --dearmor > /usr/share/keyrings/google-linux-signing-keyring.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/google-linux-signing-keyring.gpg] http://dl.google.com/linux/chrome/deb/ ${CHROME_VERSION} main" \
        > /etc/apt/sources.list.d/google.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends google-chrome-${CHROME_VERSION} \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

COPY app/requirements.txt .
RUN python3 -m venv /opt/venv \
    && /opt/venv/bin/pip install --upgrade pip \
    && /opt/venv/bin/pip install --no-cache-dir -r requirements.txt \
    && /opt/venv/bin/seleniumbase get uc_driver stable \
    && /opt/venv/bin/seleniumbase get chromedriver stable

COPY app/ .

RUN useradd -m -u 10001 appuser \
    && chown -R appuser:appuser /app /opt/venv

ENV VIRTUAL_ENV=/opt/venv
ENV PATH=/opt/venv/bin:$PATH

EXPOSE 5100

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

USER appuser

ENTRYPOINT ["/usr/bin/tini", "--", "/entrypoint.sh"]
