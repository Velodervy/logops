FROM nginx:latest
COPY conf/nginx.conf /etc/logops/nginx.conf
ARG web_port
EXPOSE ${web_port}
USER nginx
HEALTHCHECK --interval=3s --timeout=2s --retries=5 CMD curl -fsS "http://127.0.0.1:$web_port/health" || exit 1
ENTRYPOINT ["sh", "-ec", "envsubst '$web_port' < /etc/logops/nginx.conf > /tmp/nginx.conf && exec nginx -c /tmp/nginx.conf -g 'daemon off;'"]
