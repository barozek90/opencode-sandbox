# OpenCode Sandbox

Izolowany obraz Docker z [opencode](https://github.com/sst/opencode).  
Agent widzi **tylko** zamontowany katalog i zmienne, które mu przekażesz.

## Gotowy obraz

Obraz jest dostępny na [Docker Hub](https://hub.docker.com/r/barozek/opencode-sandbox):

```bash
docker pull barozek/opencode-sandbox:latest
docker run -it --rm \
  --env-file .env \
  -v /ścieżka/do/projektu:/workspace \
  barozek/opencode-sandbox:latest
```

---

## Budowanie obrazu

```bash
docker build -t opencode-sandbox .
```

---

## Uruchomienie

Obraz obsługuje dwa sposoby przekazania konfiguracji – wybierz jeden.

### Wariant 1 – plik `.env`

```bash
cp .env.example .env
# uzupełnij .env (klucz API, opcjonalnie proxy)

docker run -it --rm \
  --env-file /ścieżka/do/.env \
  -v /ścieżka/do/projektu:/workspace \
  opencode-sandbox
```

### Wariant 2 – flagi `-e` bezpośrednio

```bash
docker run -it --rm \
  -e ANTHROPIC_API_KEY=sk-ant-... \
  -v /ścieżka/do/projektu:/workspace \
  opencode-sandbox
```

---

## Opcje

### Proxy

Przekaż adres zewnętrznego proxy przez `-e` lub w pliku `.env`.  
Entrypoint automatycznie skonfiguruje git i npm.

```bash
docker run -it --rm \
  --env-file .env \
  -e HTTPS_PROXY=http://10.0.0.1:8080 \
  -v /ścieżka/do/projektu:/workspace \
  opencode-sandbox
```

> Jeśli proxy jest już w `.env`, nie musisz dodawać `-e` osobno.

### SSH agent socket

Potrzebny gdy agent ma pushować przez SSH (GitHub, GitLab).

**Linux:**
```bash
docker run -it --rm \
  --env-file .env \
  -v /ścieżka/do/projektu:/workspace \
  -v "$SSH_AUTH_SOCK":/run/ssh/agent.sock:ro \
  opencode-sandbox
```

**macOS:**
```bash
docker run -it --rm \
  --env-file .env \
  -v /ścieżka/do/projektu:/workspace \
  -v /run/host-services/ssh-auth.sock:/run/ssh/agent.sock:ro \
  opencode-sandbox
```

### Wszystko razem

```bash
docker run -it --rm \
  --env-file .env \
  -e HTTPS_PROXY=http://10.0.0.1:8080 \
  -v /ścieżka/do/projektu:/workspace \
  -v "$SSH_AUTH_SOCK":/run/ssh/agent.sock:ro \
  opencode-sandbox
```

---

## Zmienne środowiskowe

| Zmienna | Wymagana | Opis |
|---|---|---|
| `ANTHROPIC_API_KEY` | jeden z trzech | klucz Anthropic |
| `OPENAI_API_KEY` | jeden z trzech | klucz OpenAI |
| `OPENROUTER_API_KEY` | jeden z trzech | klucz OpenRouter |
| `HTTP_PROXY` | nie | adres proxy dla HTTP |
| `HTTPS_PROXY` | nie | adres proxy dla HTTPS |
| `NO_PROXY` | nie | wyjątki od proxy, np. `localhost,127.0.0.1` |
| `GIT_USER_NAME` | nie | nazwa autora commitów |
| `GIT_USER_EMAIL` | nie | email autora commitów |

---

## Co agent widzi

| Zasób | Dostęp |
|---|---|
| `/workspace` | tak – to co zamontowałeś przez `-v` |
| Reszta systemu plików hosta | nie |
| Zmienne API | tylko te przekazane przez `-e` / `--env-file` |
| Sieć | izolowany bridge; ruch przez proxy jeśli podane |
| Root w kontenerze | nie – user `agent` (uid 1001) |

---

## Bash zamiast opencode (debug)

```bash
docker run -it --rm \
  --env-file .env \
  -v /ścieżka/do/projektu:/workspace \
  opencode-sandbox bash
```

---

## Optymalizacja kosztów / tokenów

Folder `config/` zawiera trzy pliki ładowane automatycznie przez entrypoint:

```
config/
├── instructions.md     ← instrukcje stylu dla modelu (zwięzłość, brak preambuły)
├── opencode.json       ← model, limit max_tokens
└── .opencodeignore     ← pliki wykluczone z kontekstu agenta
```

### `instructions.md` – co robi

Instruuje model żeby:
- nie pisał preambuł i pożegnań
- edytował tylko zmieniane linie (nie przepisywał całych plików)
- nie komentował kodu bez potrzeby
- czytał pliki selektywnie, nie skanował całego repo

Jeśli w workspace jest już `CLAUDE.md` lub `AGENTS.md` – entrypoint **nie nadpisuje** Twojego pliku.

### `opencode.json` – model i limity

```json
{
  "model": "anthropic/claude-sonnet-4-5",
  "provider": {
    "anthropic": { "options": { "max_tokens": 4096 } }
  }
}
```

Zmień model na tańszy jeśli zadania są proste:
- `anthropic/claude-haiku-4-5` – najtaniej, wystarczy do prostych edycji
- `anthropic/claude-sonnet-4-5` – balans (domyślnie)
- `anthropic/claude-opus-4-5` – do złożonych zadań architektonicznych

### `.opencodeignore` – co jest wykluczone z kontekstu

`node_modules/`, `dist/`, `build/`, logi, media, lockfiles, pliki binarne, `.env`.  
Edytuj według potrzeb projektu.

### Nadpisanie konfiguracji w runtime

```bash
# inny model bez przebudowania obrazu
docker run -it --rm \
  --env-file .env \
  -e OPENCODE_MODEL=anthropic/claude-haiku-4-5 \
  -v /ścieżka/do/projektu:/workspace \
  opencode-sandbox
```

---

## Trwałość sesji między kontenerami

### Gdzie opencode trzyma sesje

Sesje są przechowywane w `~/.local/share/opencode/storage` – czyli wewnątrz kontenera, który jest efemeryczny. Bez volume po `docker run` wszystko znika.

### Rozwiązanie: zamontuj katalog sesji jako volume

Stwórz na hoście katalog który będzie trwałym magazynem sesji:

```bash
mkdir -p ~/.opencode-sessions
```

Dodaj `-v` do `docker run`:

```bash
docker run -it --rm \
  --env-file .env \
  -v /ścieżka/do/projektu:/workspace \
  -v ~/.opencode-sessions:/home/agent/.local/share/opencode \
  opencode-sandbox
```

Od tej chwili sesje przeżywają restart kontenera.

### Wznawianie sesji

Po uruchomieniu kontenera z tym samym volume masz dwie opcje:

**W TUI** – wciśnij `<leader>l` (domyślnie `ctrl+x` potem `l`) lub wpisz `/sessions`.
Zobaczysz listę poprzednich sesji posortowaną po dacie. Wybierz i kontynuuj.

**Bezpośrednio z terminala** – wznów ostatnią sesję bez wchodzenia w menu:

```bash
docker run -it --rm \
  --env-file .env \
  -v /ścieżka/do/projektu:/workspace \
  -v ~/.opencode-sessions:/home/agent/.local/share/opencode \
  opencode-sandbox opencode --continue
```

### Uwaga: ścieżka workspace musi być taka sama

Sesje są powiązane z katalogiem w którym opencode był uruchomiony.
Ponieważ zawsze montujemy projekt jako `/workspace`, ścieżka jest zawsze taka sama – sesje będą się poprawnie dopasowywać niezależnie od tego gdzie faktycznie leży projekt na hoście.

### Wiele projektów – jeden volume sesji

Możesz używać jednego katalogu sesji dla wielu projektów. Opencode rozróżnia je po ścieżce i ID projektu (na podstawie git remote lub nazwy katalogu). W `/sessions` zobaczysz sesje tylko dla aktualnego projektu (czyli aktualnie zamontowanego `/workspace`).

### Opcjonalnie: nazwany Docker volume zamiast katalogu hosta

```bash
docker volume create opencode-sessions

docker run -it --rm \
  --env-file .env \
  -v /ścieżka/do/projektu:/workspace \
  -v opencode-sessions:/home/agent/.local/share/opencode \
  opencode-sandbox
```

Docker volume jest nieco szybszy niż bind mount na macOS.
