FROM nginx:latest AS build
COPY conf/nginx.conf /etc/logops/nginx.conf
RUN set -eu; \
    mkdir -p /rootfs/tmp /rootfs/var/log/nginx; chmod 1777 /rootfs/tmp; \
    binaries="/usr/sbin/nginx /usr/bin/curl /usr/bin/envsubst /bin/sh /usr/bin/whoami"; \
    libs=$(ldd $binaries | awk '$3 ~ "^/" {print $3} $1 ~ "^/" && $1 !~ /:$/ {print $1}' | sort -u); \
    cp -L --parents $binaries $libs /etc/passwd /etc/group /etc/logops/nginx.conf /rootfs/

FROM scratch
COPY --from=build /rootfs/ /
ARG web_port
EXPOSE ${web_port}
USER nginx
HEALTHCHECK --interval=3s --timeout=2s --retries=5 CMD curl -fsS "http://127.0.0.1:$web_port/health" || exit 1
ENTRYPOINT ["/bin/sh", "-ec", "envsubst '$web_port' < /etc/logops/nginx.conf > /tmp/nginx.conf && exec nginx -e stderr -c /tmp/nginx.conf -g 'daemon off;'"]
