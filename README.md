# YouTube AI Media Network (YAMN) — Fase 1

Entorno local de desarrollo para Windows + Docker Desktop + n8n + PostgreSQL.

## 1. Requisitos

- Windows 10/11 compatible con Docker Desktop.
- Virtualización activada en BIOS/UEFI.
- WSL 2 actualizado.
- Docker Desktop con backend WSL 2.
- Git para Windows.
- Cuenta/API key de OpenAI con facturación habilitada.

## 2. Preparar variables

En PowerShell, desde la carpeta raíz del proyecto:

```powershell
Copy-Item .env.example .env
```

Genera una clave de cifrado aleatoria de 32 bytes:

```powershell
$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$bytes = New-Object byte[] 32
$rng.GetBytes($bytes)
$rng.Dispose()
$encryptionKey = ([BitConverter]::ToString($bytes)).Replace("-", "").ToLower()
$encryptionKey
```

Pega el resultado en `N8N_ENCRYPTION_KEY` dentro de `.env`.
Cambia también `POSTGRES_PASSWORD` por una contraseña larga y aleatoria.

No compartas el archivo `.env` ni subas sus valores a GitHub.

## 3. Iniciar servicios

```powershell
docker compose config
docker compose up -d
docker compose ps
```

Abrir n8n:

http://localhost:5678

La primera vez n8n pedirá crear el usuario propietario.

## 4. Comprobar PostgreSQL

```powershell
docker compose exec postgres psql -U yamn_app -d yamn -c "\dt"
docker compose exec postgres psql -U yamn_app -d yamn -c "SELECT slug, display_name FROM channels ORDER BY slug;"
```

## 5. Crear credenciales en n8n

### OpenAI (HTTP Header Auth)

En n8n: Credentials > Add credential > HTTP Header Auth.

- Name: Authorization
- Value: Bearer TU_OPENAI_API_KEY

Guarda con el nombre `OpenAI Header Auth`.

### PostgreSQL

En n8n: Credentials > Add credential > Postgres.

- Host: postgres
- Database: yamn
- User: yamn_app
- Password: el valor de POSTGRES_PASSWORD en `.env`
- Port: 5432
- SSL: desactivado (red privada de Docker local)

Guarda con el nombre `YAMN PostgreSQL`.

## 6. Importar WF-001

En n8n:
1. Workflows > Add workflow.
2. Menú de workflow > Import from File.
3. Selecciona `automation/workflows/WF-001-ideas-historia.json`.
4. Abre el nodo `Generar ideas con OpenAI` y selecciona `OpenAI Header Auth`.
5. Abre el nodo `Guardar ideas en PostgreSQL` y selecciona `YAMN PostgreSQL`.
6. Guarda el workflow.
7. Ejecuta `Test workflow`.

El workflow crea tres ideas editoriales para el canal piloto `historia` y las inserta en `content_ideas`.

Este primer workflow genera ideas a partir del modelo; todavía NO consulta tendencias en tiempo real ni verifica fuentes. La investigación con fuentes se implementará en la siguiente iteración.

## 7. Consultar ideas guardadas

```powershell
docker compose exec postgres psql -U yamn_app -d yamn -c "SELECT title, format, score, status, created_at FROM content_ideas ORDER BY created_at DESC LIMIT 10;"
```

## 8. Detener y reiniciar

```powershell
docker compose stop
docker compose start
```

Para apagar y eliminar contenedores sin borrar los datos:

```powershell
docker compose down
```

**No ejecutes `docker compose down -v`** salvo que quieras borrar permanentemente los volúmenes y la base de datos.

## 9. Git

```powershell
git init
git add .
git commit -m "chore: initial YAMN infrastructure"
git branch -M main
git remote add origin https://github.com/TU_USUARIO/youtube-ai-network.git
git push -u origin main
```

Crea el repositorio como privado. Comprueba que `.env` no aparece en `git status` antes de hacer push.

## 10. Seguridad y límites

- n8n solo se publica en `127.0.0.1`; no abras el puerto 5678 al router ni a Internet.
- No guardes API keys en nodos, prompts, JSON del workflow ni Git.
- Conserva `N8N_ENCRYPTION_KEY`: n8n la usa para cifrar credenciales.
- El SQL `database/init.sql` se ejecuta solo al inicializar un volumen PostgreSQL vacío. Si cambias el esquema más adelante, crea migraciones SQL nuevas; no borres el volumen para aplicar cambios.
- Haz backups periódicos antes de actualizar imágenes o modificar el esquema.
