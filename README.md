# devops-memos

Учебный проект по дисциплине «Основы DevOps». Использован [Memos 26.11.0](https://github.com/usememos/memos/tree/26.11.0), коммит `b40d8a7b573774c52b022c8d6537d6baf2129dc0`. Лицензия MIT сохранена в LICENSE. Автоматизация исходного проекта заменена учебным заданием.

Файлы для сборки пакета course-app находятся в `packaging/`, конфигурация PostgreSQL — в `stand/compose.yaml`. Для запуска нужны локальные секреты, которые в репозиторий не входят.

Для проверки интерфейса используйте Node.js 24 и pnpm 11.0.1.

```bash
cd web
pnpm install --frozen-lockfile
pnpm test
```
