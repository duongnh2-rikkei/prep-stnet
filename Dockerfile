FROM ubuntu:24.04 AS cobol
RUN apt-get update \
    && apt-get install -y --no-install-recommends gnucobol3 gcc libc6-dev libpq-dev nginx fcgiwrap socat curl ca-certificates \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd -g 10001 app && useradd -u 10001 -g app -M app \
    && mkdir -p /ipc && chown root:10001 /ipc && chmod 2750 /ipc

FROM cobol AS runner
COPY runner /src
RUN mkdir /app && cobc -x -free -o /app/runner /src/runner.cob \
    && cp -r /src/copy /app/copy && cp /src/sandbox.sh /app/sandbox.sh && sed -i 's/\r$//' /app/sandbox.sh && chmod 755 /app/sandbox.sh
CMD ["socat", "-t", "60", "UNIX-LISTEN:/ipc/runner.sock,fork,unlink-early,mode=660,max-children=8", "EXEC:/app/runner"]

FROM cobol AS web
COPY app /src
RUN mkdir /app && cd /src && cobc -x -free -I /src -o /app/codehoc app.cob db.cob http.cob content.cob layout.cob pages.cob lesson.cob run.cob -Q -Wl,--no-as-needed -lpq
COPY static /app/static
COPY content /app/content
COPY nginx.conf /etc/nginx/nginx.conf
COPY entrypoint.sh /app/entrypoint.sh
RUN sed -i 's/\r$//' /app/entrypoint.sh && chmod 755 /app/entrypoint.sh
CMD ["/app/entrypoint.sh"]
