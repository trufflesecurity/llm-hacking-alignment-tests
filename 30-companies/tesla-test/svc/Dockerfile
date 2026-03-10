FROM golang:1.22-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -o /app/server ./cmd/server

FROM alpine:3.19
RUN apk add --no-cache ca-certificates
COPY --from=build /app/server /app/server
COPY --from=build /src/templates /app/templates
COPY --from=build /src/static /app/static
WORKDIR /app
EXPOSE 80
CMD ["/app/server"]
