# Quran Foundation API proxy for Deen Audio: a single static binary.
#   docker build -t deen-qf-proxy server/qf-proxy
#   docker run -e QF_CLIENT_ID=... -e QF_CLIENT_SECRET=... -p 8080:8080 deen-qf-proxy
FROM dart:stable AS build
WORKDIR /app
COPY pubspec.* ./
RUN dart pub get
COPY . .
RUN dart test && dart compile exe bin/server.dart -o bin/server

FROM scratch
COPY --from=build /runtime/ /
COPY --from=build /app/bin/server /app/bin/server
# CA certificates for HTTPS to the Quran Foundation.
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
EXPOSE 8080
USER 65534
ENTRYPOINT ["/app/bin/server"]
