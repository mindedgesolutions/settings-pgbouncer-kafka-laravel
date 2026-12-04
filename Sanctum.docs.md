## For captcha

public > fonts > arial > ARIAL.TTF is required

## Command to backup DB

"C:\Program Files\PostgreSQL\18\bin\pg_dump.exe" -h localhost -p 5435 -U postgres -d wbsports_db -F p -v -f "C:\Users\hp\Documents\wbsports_db_backup.sql"

## Command to restore DB

"C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5435 -U postgres -d wbsports_restore_test -v ON_ERROR_STOP=1 -f "C:\Users\hp\Documents\wbsports_db_backup.sql"

## Sanctum SPA configuration

1. Add in bootstrap > app.php > withMiddleware block:

---

`$middleware->statefulApi()` (without tilts ``)

2. Add in .env (for dev):

---

SESSION_DRIVER=database
SESSION_LIFETIME=120
SESSION_SECURE_COOKIE=false
SESSION_HTTP_ONLY=true
SESSION_SAME_SITE=lax

SESSION_ENCRYPT=false
SESSION_PATH=/
SESSION_DOMAIN=null

SANCTUM_STATEFUL_DOMAINS="localhost:5173,127.0.0.1:5173,localhost:8000,127.0.0.1:8000"

3. Add in .env (for prod)

---

SESSION_DRIVER=database
SESSION_LIFETIME=120
SESSION_SECURE_COOKIE=true
SESSION_HTTP_ONLY=true
SESSION_SAME_SITE=lax

SESSION_ENCRYPT=false
SESSION_PATH=/
SESSION_DOMAIN=null

SANCTUM_STATEFUL_DOMAINS="production_url,www.production_url"

## Routes:

1. login and logout routes should be in web.php
2. rest of the routes should be in api.php

## Frontend:

1. Axios instance:

---

import axios from 'axios';

export const simpleFetch = axios.create({
baseURL: '/',
withCredentials: true,
withXSRFToken: true,
headers: {
Accept: 'application/json',
'Content-Type': 'application/json',
},
});

2. vite.config.ts proxy blocks:

---

proxy: {
'/api': {
target: 'http://localhost:8080',
changeOrigin: true,
timeout: 60000,
},
'/sanctum': {
target: 'http://localhost:8080',
changeOrigin: true,
},
'/auth/login': {
target: 'http://localhost:8080',
changeOrigin: true,
},
'/auth/logout': {
target: 'http://localhost:8080',
changeOrigin: true,
},
},
