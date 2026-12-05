# MikroTik CHR 7.21.5 — dijalankan via QEMU di dalam container
FROM debian:bookworm-slim

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    qemu-system-x86 \
    qemu-utils \
    seabios \
    ca-certificates \
  && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/chr

COPY chr-7.21.5.img /opt/chr/chr.img
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh \
  && mkdir -p /data

VOLUME ["/data"]

# SSH, WebFig, Winbox, API
# + VPN remote access - home MikroTik (3168 Winbox, 4168 API, 5168 WebFig, 6168-11168 AP1-AP6)
# + client clshp151S1-M (3136 Winbox)
EXPOSE 22 80 443 8291 8728 8729 3168 4168 5168 6168 7168 8168 9168 10168 11168 3136

ENV RAM_MB=512 \
    SMP=1 \
    DATA_DIR=/data \
    CHR_BASE_IMG=/opt/chr/chr.img

ENTRYPOINT ["/entrypoint.sh"]
