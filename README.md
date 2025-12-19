# Cache Layer Application - Specifications

Репозиторий содержит спецификации пакетов и файрвол-правила для приложения cache-layer-app.

## Структура

```
.
├── rules.sh                  # Скрипт настройки iptables для VM1 и VM2
├── backend/
│   └── debian/
│       └── control           # Debian package spec для Backend API
└── proxy/
    └── rpm/
        └── proxy-api.spec    # RPM spec для Proxy API
```

## Архитектура

- **VM1 (Ubuntu 192.168.56.102)**: Backend API + PostgreSQL
- **VM2 (CentOS 192.168.56.101)**: Proxy API + Redis

## Использование

### Firewall Rules

```bash
# На VM1 (Ubuntu)
sudo ./rules.sh vm1

# На VM2 (CentOS)
sudo ./rules.sh vm2

# Показать текущие правила
sudo ./rules.sh show

# Сбросить правила
sudo ./rules.sh reset
```

### Сборка пакетов

**Backend (Debian/Ubuntu):**
```bash
dpkg-deb --build backend backend-api_1.0.0_amd64.deb
```

**Proxy (CentOS/RHEL):**
```bash
rpmbuild -ba proxy/rpm/proxy-api.spec
```

## Endpoints

**Backend API (8080)**
- `GET /user?id=X` - Получить пользователя по ID
- `GET /health` - Проверка здоровья

**Proxy API (5000)**
- `GET /user?id=X` - Получить пользователя (с кэшированием)
- `GET /health` - Проверка здоровья
- `POST /cache/flush` - Сбросить кэш

## Автор

DevOps Team

