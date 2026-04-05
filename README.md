# Docker Service Install Scripts

> 快速在 Linux 服务器上部署 Redis 和 Caddy Web Server 的 Docker 安装脚本

## 概述

本项目提供了一系列便捷的安装脚本，用于在 Linux 服务器上通过 Docker 快速部署常用服务。目前支持：

- **Redis** - 高性能内存数据库
- **Caddy** - 现代化的 Web 服务器，支持自动 HTTPS

## 快速安装

### 方式一：一键安装脚本（推荐）

```bash
curl -fsSL https://raw.githubusercontent.com/hmstudio-labs/shell/main/install.sh | bash
```

运行后按照提示选择需要安装的服务：

```
Select service to install:
  1) Redis
  2) Caddy
  3) All
  4) Exit
```

### 方式二：直接指定安装服务

```bash
# 安装 Redis
curl -fsSL https://raw.githubusercontent.com/hmstudio-labs/shell/main/install.sh | bash -s redis

# 安装 Caddy
curl -fsSL https://raw.githubusercontent.com/hmstudio-labs/shell/main/install.sh | bash -s caddy

# 安装全部
curl -fsSL https://raw.githubusercontent.com/hmstudio-labs/shell/main/install.sh | bash -s all
```

### 方式三：单独下载安装脚本

#### 安装 Redis

```bash
curl -fsSL https://raw.githubusercontent.com/hmstudio-labs/shell/main/redis-docker-install.sh | bash
```

或下载后执行：

```bash
wget https://raw.githubusercontent.com/hmstudio-labs/shell/main/redis-docker-install.sh
bash redis-docker-install.sh
```

#### 安装 Caddy

```bash
curl -fsSL https://raw.githubusercontent.com/hmstudio-labs/shell/main/caddy-docker-install.sh | bash
```

或下载后执行：

```bash
wget https://raw.githubusercontent.com/hmstudio-labs/shell/main/caddy-docker-install.sh
bash caddy-docker-install.sh
```

## 前置要求

- **操作系统**: Linux (Ubuntu, Debian, CentOS, Rocky Linux 等)
- **Docker**: 需要先安装 Docker

如果尚未安装 Docker，请运行：

```bash
curl -fsSL https://get.docker.com | sh
```

## 服务详情

### Redis

安装脚本会自动完成以下操作：

- 创建必要的目录结构 (`/volumes/redis/data`, `/volumes/redis/conf`)
- 生成默认的 `redis.conf` 配置文件
- 拉取 Redis 8.2.3 Docker 镜像
- 使用 host 网络模式启动容器（无需端口映射）
- 配置数据持久化和 AOF 日志

**默认配置：**

| 配置项 | 值 |
|--------|-----|
| 容器名称 | `redis` |
| 镜像版本 | `redis:8.2.3` |
| 端口 | `6379` |
| 数据目录 | `/volumes/redis/data` |
| 配置文件 | `/volumes/redis/conf/redis.conf` |
| 网络模式 | `host` |

**常用命令：**

```bash
# 连接 Redis CLI
docker exec -it redis redis-cli

# 查看日志
docker logs -f redis

# 停止服务
docker stop redis

# 启动服务
docker start redis

# 重启服务
docker restart redis

# 删除服务
docker rm -f redis
```

**配置文件位置：** `/volumes/redis/conf/redis.conf`

建议修改的配置项：
- `requirepass` - 设置密码（安全）
- `maxmemory` - 设置最大内存限制

### Caddy

安装脚本会自动完成以下操作：

- 创建必要的目录结构 (`/volumes/caddy/{data,config,logs,site}`)
- 生成默认的 `Caddyfile` 配置文件
- 创建欢迎页面 (`index.html`)
- 拉取最新 Caddy Docker 镜像
- 使用 host 网络模式启动容器
- 配置访问日志和错误日志

**默认配置：**

| 配置项 | 值 |
|--------|-----|
| 容器名称 | `caddy` |
| 镜像版本 | `caddy:latest` |
| HTTP 端口 | `80` |
| HTTPS 端口 | `443` |
| 数据目录 | `/volumes/caddy/data` |
| 配置文件 | `/volumes/caddy/config/Caddyfile` |
| 日志目录 | `/volumes/caddy/logs` |
| 站点目录 | `/volumes/caddy/site` |
| 网络模式 | `host` |

**常用命令：**

```bash
# 查看日志
docker logs -f caddy

# 查看访问日志
tail -f /volumes/caddy/logs/access.log

# 查看错误日志
tail -f /volumes/caddy/logs/error.log

# 重新加载配置
docker exec -it caddy caddy reload

# 停止服务
docker stop caddy

# 启动服务
docker start caddy

# 重启服务
docker restart caddy

# 删除服务
docker rm -f caddy
```

**配置文件位置：** `/volumes/caddy/config/Caddyfile`

**示例配置：**

```caddyfile
# 静态网站
example.com {
    root * /site/example
    file_server
}

# 反向代理
api.example.com {
    reverse_proxy localhost:3000
}
```

## 目录结构

安装后会在服务器上创建以下目录结构：

```
/volumes/
├── redis/
│   ├── data/           # Redis 数据文件
│   └── conf/
│       └── redis.conf  # Redis 配置文件
└── caddy/
    ├── data/           # SSL 证书等数据
    ├── config/
    │   └── Caddyfile   # Caddy 配置文件
    ├── logs/
    │   ├── access.log  # 访问日志
    │   └── error.log   # 错误日志
    └── site/           # 静态网站文件
        └── index.html
```

## 常见问题

### 1. 容器无法启动

检查 Docker 是否正常运行：

```bash
docker ps
```

查看容器日志：

```bash
docker logs redis
docker logs caddy
```

### 2. 端口被占用

如果默认端口已被占用，可以修改配置文件中的端口设置，或停止占用端口的服务。

### 3. 权限问题

如果遇到权限问题，可能需要使用 `sudo` 运行脚本，或调整目录权限：

```bash
sudo chown -R $USER:$USER /volumes
```

### 4. Redis 连接失败

确认 Redis 容器正在运行：

```bash
docker ps | grep redis
```

检查防火墙规则是否允许 6379 端口访问。

### 5. Caddy 无法获取 SSL 证书

- 确保域名已正确解析到服务器 IP
- 确保 80 和 443 端口可从公网访问
- 检查 Caddy 日志获取详细错误信息

## 安全建议

1. **设置 Redis 密码**：编辑 `/volumes/redis/conf/redis.conf`，取消 `requirepass` 注释并设置强密码

2. **配置防火墙**：仅开放必要的端口

3. **定期备份**：备份 `/volumes` 目录下的数据

4. **更新镜像**：定期更新 Docker 镜像获取安全补丁

## 项目地址

- **GitHub**: https://github.com/hmstudio-labs/shell

## 贡献

欢迎提交 Issue 和 Pull Request！

## 许可证

MIT License
