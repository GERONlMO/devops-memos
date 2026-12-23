# Подготовка чистой Ubuntu 24.04 для Compose

Проверено с ansible-core 2.19.15. Управляющая машина использует Python 3 и Bash. Целевой узел — Ubuntu 24.04 amd64 с Python 3, iptables, nftables, SSH и пользователем ubuntu с sudo без пароля. Адрес 127.0.0.1 и порт 2223 соответствуют локальному пробросу QEMU. Для другой машины измените inventory.ini и адрес SSH в команде передачи.

Используйте доверенный ключ хоста из консоли ВМ. Путь к своему ключу SSH задайте в ANSIBLE_PRIVATE_KEY_FILE. Убедитесь, что адрес и порт соответствуют новой машине. Рабочие ключи и набор пакетов храните вне Git.

Из каталога ansible выполните команды по порядку.

```bash
set -euo pipefail
cache=$(mktemp -d)
bash prepare-packages.sh "$cache"
ansible -i inventory.ini stand -m ping
ansible-playbook -i inventory.ini site.yml --syntax-check
ssh -i "$ANSIBLE_PRIVATE_KEY_FILE" -p 2223 ubuntu@127.0.0.1 \
  'sudo install -d -m 755 /var/cache/course-docker && sudo tar --no-same-owner -C /var/cache/course-docker -xf -' < "$cache/docker.tar"
ansible-playbook -i inventory.ini site.yml --become --tags bootstrap
```

Контроллер загружает пакеты из официального репозитория Docker для Ubuntu Noble. Список версий и контрольных сумм зафиксирован в docker.sha256. Целевой узел повторно сверяет пакеты с контрольными суммами на контроллере. Playbook проверяет установленные версии, устанавливает недостающие пакеты через dpkg, включает службу и запрашивает версии Docker и Compose. Передача пакетов отдельно от установки позволяет работать без доступа из гостевой ОС к внешнему репозиторию.

Этот шаг подготавливает Docker. Данные и конфигурация Memos восстанавливаются следующим шагом проекта.
