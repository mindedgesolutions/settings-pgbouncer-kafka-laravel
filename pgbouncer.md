## PgBouncer download link (or search in ChatGPT and download .zip only)

https://github.com/pgbouncer/pgbouncer/releases/tag/pgbouncer_1_26_1?utm_source=chatgpt.com

1. Extract .zip
2. My pgbouncer path: C:\pgbouncer
3. Open CMD in this path and run: .\pgbouncer.exe --version (1.26)

## Step by step configuration (C:\pgbouncer)

Note: If PgBouncer doesn't come with a 'logs' folder, open PowerShell and run:
New-Item -ItemType Directory -Path "C:\pgbouncer\logs" -Force

1. `pgbouncer.ini` configuration:

[databases]

; WBSarathi - Read pool
wbs_read = host=127.0.0.1 port=5435 dbname=wbsarathi_db pool_size=5 max_db_connections=5

; WBSarathi - Write pool
wbs_write = host=127.0.0.1 port=5435 dbname=wbsarathi_db pool_size=5 max_db_connections=5

[pgbouncer]

; Network
listen_addr = 127.0.0.1
listen_port = 6432

; Authentication
auth_type = scram-sha-256
auth_file = C:/pgbouncer/userlist.txt

; Connection pooling
pool_mode = transaction
max_client_conn = 100
default_pool_size = 5
min_pool_size = 0
reserve_pool_size = 0

; Prepared statements
max_prepared_statements = 200

; Timeouts
query_wait_timeout = 10
server_connect_timeout = 15
server_idle_timeout = 60

; Administration
admin_users = postgres
stats_users = postgres

; Logging
logfile = C:/pgbouncer/logs/pgbouncer.log
log_connections = 1
log_disconnections = 1
log_pooler_errors = 1

; Windows service
service_name = PgBouncer

2. `userlist.txt`: "postgres" "postgres" <!-- DB username DB password -->

3. Open CMD from `C:\pgbouncer` and run: .\pgbouncer.exe .\pgbouncer.ini

4. This will start pgbouncer

5. Update Laravel .env:

<!-- Default database connection -->

DB_CONNECTION=pgsql
DB_HOST=127.0.0.1
DB_PORT=6432
DB_DATABASE=wbs_write
DB_USERNAME=postgres
DB_PASSWORD=postgres

<!-- PgBouncer read connection -->

DB_READ_HOST=127.0.0.1
DB_READ_PORT=6432
DB_READ_DATABASE=wbs_read

<!-- PgBouncer write connection -->

DB_WRITE_HOST=127.0.0.1
DB_WRITE_PORT=6432
DB_WRITE_DATABASE=wbs_write

<!-- Direct PostgreSQL connection -->

DB_DIRECT_HOST=127.0.0.1
DB_DIRECT_PORT=5435
DB_DIRECT_DATABASE=wbsarathi_db

6. Update Laravel `config/database.php`:

'pgsql' => [

    'driver' => 'pgsql',

    // Read connection
    'read' => [
        'host' => env('DB_READ_HOST', '127.0.0.1'),
        'port' => env('DB_READ_PORT', '6432'),
        'connect_via_database' => env('DB_READ_DATABASE'),
    ],

    'sticky' => true,

    // Write connection
    'write' => [
        'host' => env('DB_WRITE_HOST', '127.0.0.1'),
        'port' => env('DB_WRITE_PORT', '6432'),
        'connect_via_database' => env('DB_WRITE_DATABASE'),
    ],

    // Default connection
    'host' => env('DB_HOST', '127.0.0.1'),
    'port' => env('DB_PORT', '6432'),

    // Actual PostgreSQL database
    'database' => env('DB_DIRECT_DATABASE', 'wbsarathi_db'),

    // PgBouncer database alias
    'connect_via_database' => env('DB_DATABASE'),

    'username' => env('DB_USERNAME', 'postgres'),
    'password' => env('DB_PASSWORD', ''),

    'charset' => env('DB_CHARSET', 'utf8'),
    'prefix' => '',
    'prefix_indexes' => true,
    'search_path' => 'public',
    'sslmode' => env('DB_SSLMODE', 'prefer'),

    // PDO options for transaction pooling
    'options' => [
        \PDO::ATTR_EMULATE_PREPARES => true,
        \PDO::ATTR_PERSISTENT => false,
    ],

],

'pgsql_direct' => [

    'driver' => 'pgsql',

    'host' => env('DB_DIRECT_HOST', '127.0.0.1'),
    'port' => env('DB_DIRECT_PORT', '5435'),
    'database' => env('DB_DIRECT_DATABASE', 'wbsarathi_db'),

    'username' => env('DB_USERNAME', 'postgres'),
    'password' => env('DB_PASSWORD', ''),

    'charset' => env('DB_CHARSET', 'utf8'),
    'prefix' => '',
    'prefix_indexes' => true,
    'search_path' => 'public',
    'sslmode' => env('DB_SSLMODE', 'prefer'),

],

7. Run: php artisan config:clear

8. For testing in Tinker, you may run the following commands:
   a. php artisan tinker
   b. config('database.default') <!-- pgsql -->
   c. config('database.connections.pgsql.database'); <!-- wbsarathi_db -->
   d. config('database.connections.pgsql.read.connect_via_database') <!-- wbs_read -->
   e. config('database.connections.pgsql.write.connect_via_database') <!-- wbs_write -->
   f. DB::selectOne('
   SELECT
   current_database(),
   current_user,
   inet_server_port(),
   pg_backend_pid()
   ');

## When I do the above settings, queries automatically started using default connections

SaMaster::all() <!-- Automatically uses read connection -->

SaMaster::create($data) <!-- Automatically uses write connection -->

SaMaster::where('id', $id)->update($data) <!-- Automatically uses write connection -->

SaMaster::where('id', $id)->delete(); <!-- Automatically uses write connection -->

## Understanding each PgBouncer configuration parameter

Parameter: max_client_conn
Purpose: Maximum client connections accepted by PgBouncer
Unit: Connections

Parameter: default_pool_size
Purpose: Default PostgreSQL server connections per database/user pool
Unit: Connections

Parameter: min_pool_size
Purpose: Minimum server connections maintained in eligible pools
Unit: Connections

Parameter: reserve_pool_size
Purpose: Additional connections available under contention
Unit: Connections

Parameter: reserve_pool_timeout
Purpose: Waiting time before reserve connections may be used
Unit: Seconds

Parameter: query_wait_timeout
Purpose: Maximum time a query can wait for a server connection
Unit: Seconds

Parameter: max_prepared_statements
Purpose: Protocol-level prepared statements tracked per server connection
Unit: Statements

Parameter: max_db_connections
Purpose: Server connection limit for a configured database alias
Unit: Connections

Parameter: server_idle_timeout
Purpose: Idle server connection lifetime
Unit: Seconds

Parameter: pool_mode
Purpose: When server connections are returned to the pool
Unit: Mode

## pgAdmin some important commands (understand PostgreSQL)

1. SHOW max_connections;
2. SHOW shared_buffers;
3. SHOW work_mem;
4. SHOW effective_cache_size;
5. SHOW statement_timeout;

## To check the connection (local only)

1. php artisan tinker
2. DB::select('SELECT current_database()');

## Reading record query (manual)

SaMaster::on('pgsql_read')
->where('is_parent', true)
->orderBy('name')
->get();

## Writing record query (manual)

SaMaster::on('pgsql_write')->create([
'name' => 'Example',
'is_parent' => true,
]);

## Updating record query (manual)

SaMaster::on('pgsql_write')
->where('id', $id)
->update([
'name' => 'Updated Name',
]);

## Relationships query (manual)

SaMaster::on('pgsql_read')
->with('parent')
->get();

## PgBouncer connecting multiple databases

[databases]

; ==========================================
; PROJECT 1: WBSARATHI
; ==========================================

wbs_read = host=127.0.0.1 port=5435 dbname=wbsarathi_db pool_size=5 max_db_connections=5

wbs_write = host=127.0.0.1 port=5435 dbname=wbsarathi_db pool_size=5 max_db_connections=5

; ==========================================
; PROJECT 2: HRMS
; ==========================================

hrms_read = host=127.0.0.1 port=5435 dbname=hrms_db pool_size=5 max_db_connections=5

hrms_write = host=127.0.0.1 port=5435 dbname=hrms_db pool_size=5 max_db_connections=5

; ==========================================
; PROJECT 3: ERP
; ==========================================

erp_read = host=127.0.0.1 port=5435 dbname=erp_db pool_size=5 max_db_connections=5

erp_write = host=127.0.0.1 port=5435 dbname=erp_db pool_size=5 max_db_connections=5

## PgBouncer userlist for multiple databases

"wbs_reader" "password1"
"wbs_writer" "password2"

"hrms_reader" "password3"
"hrms_writer" "password4"

"erp_reader" "password5"
"erp_writer" "password6"

## How to verify that PgBouncer is actually helping

Once you implement PgBouncer, you should monitor it rather than simply increasing configuration values

SHOW POOLS;
SHOW STATS;

Metric: cl_waiting
Observe: Clients currently waiting for database connections

Metric: sv_active
Observe: Server connections assigned to clients

Metric: sv_idle
Observe: Available idle server connections

Metric: maxwait
Observe: Age of the oldest waiting client

Metric: avg_wait_time
Observe: Average waiting time for server assignment

Metric: avg_xact_time
Observe: Average transaction duration

Metric: avg_query_time
Observe: Average query duration

---

Observation: Many idle connections, little waiting
Possible action: Pool might be larger than necessary

Observation: Waiting clients, PostgreSQL has spare resources
Possible action: Test a larger pool

Observation: Waiting clients, PostgreSQL CPU saturated
Possible action: Optimise queries or reduce workload

Observation: High transaction duration
Possible action: Investigate long-running transactions

Observation: High database lock waits
Possible action: Investigate shared rows and conflicting transactions

Observation: Frequent connection limit errors
Possible action: Review actual client connections and max_client_conn

Observation: Increasing pool size reduces throughput
Possible action: Reduce database concurrency

## Can use this query to understand actual database connections

SELECT
state,
COUNT(\*) AS connections
FROM pg_stat_activity
WHERE datname = current_database()
GROUP BY state;

## To inspect waiting sessions

SELECT
pid,
usename,
state,
wait_event_type,
wait_event,
NOW() - xact_start AS transaction_age,
query
FROM pg_stat_activity
WHERE datname = current_database()
AND pid <> pg_backend_pid()
ORDER BY xact_start NULLS LAST;
