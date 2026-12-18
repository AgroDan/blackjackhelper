FROM --platform=$BUILDPLATFORM golang:1.26-alpine AS build
WORKDIR /src
COPY server.go Blackjack.html ./
ARG TARGETOS
ARG TARGETARCH
RUN CGO_ENABLED=0 GOOS=$TARGETOS GOARCH=$TARGETARCH go build -trimpath -ldflags="-s -w" -o /blackjack server.go

FROM scratch
COPY --from=build /blackjack /blackjack
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/blackjack"]
