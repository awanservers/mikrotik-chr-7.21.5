# MikroTik CHR 7.21.5 — dijalankan via QEMU di dalam container
FROM debian:bookworm-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    qemu-system-x86 \
    qemu-utils \
    ovmf \
    socat \
    ca-certificates \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/chr

COPY chr-7.21.5.img /opt/chr/chr.img
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh \
  && mkdir -p /data

VOLUME ["/data"]

# SSH, WebFig, Winbox, API, Zabbix, Pi-hole DNS/UI
# + VPN remote access - home MikroTik (3168 Winbox, 4168 API, 5168 WebFig, 6168-11168 AP1-AP6)
EXPOSE 22 80 443 8291 8728 8729 8081 10050 10051 8085 53 3168 4168 5168 6168 7168 8168 9168 10168 11168

ENV RAM_MB=512 \
    SMP=1 \
    DATA_DIR=/data \
    CHR_BASE_IMG=/opt/chr/chr.img \
    APPS_DISK_SIZE=20G

ENTRYPOINT ["/entrypoint.sh"]
