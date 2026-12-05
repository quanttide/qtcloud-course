# 课程云 provider：多阶段构建，镜像只跑服务、不带内容数据。
# 内容（课件正文/场景/验收标准）由 seed 写入对象存储，服务启动时从 OSS 读出——
# 数据不进镜像：改课件不需要重建镜像，也不会有两份事实源。
# OSS 配置（QTCLOUD_OSS_*）由 FC 环境变量注入（见 manifests/terraform/fc.tf）。

FROM golang:1.26-alpine AS build

RUN apk add --no-cache gcc musl-dev

WORKDIR /src

ARG GOPROXY=https://goproxy.cn,direct
ENV GOPROXY=${GOPROXY}

COPY go.mod go.sum ./
RUN go mod download

COPY . .
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/course-server ./cmd/server
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/course-seed ./cmd/seed
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/course-seed-catalog ./cmd/seed-catalog

FROM alpine:3.20

RUN addgroup -S app && adduser -S -G app app
COPY --from=build /out/course-server /usr/local/bin/course-server
COPY --from=build /out/course-seed /usr/local/bin/course-seed
COPY --from=build /out/course-seed-catalog /usr/local/bin/course-seed-catalog

USER app
EXPOSE 8080

# 启动即服务：内容已在对象存储里（部署流程负责装载），容器不 seed、不改数据
CMD ["/usr/local/bin/course-server"]
