## Setting up PgBouncer and Kafka in Laravel:

1. Add in .env

---

# Default database connection

DB_CONNECTION=pgsql
DB_HOST=127.0.0.1
DB_PORT=6432
DB_DATABASE=wbs_write
DB_USERNAME=postgres
DB_PASSWORD=postgres

# PgBouncer write connection

DB_WRITE_HOST=127.0.0.1
DB_WRITE_PORT=6432
DB_WRITE_DATABASE=wbs_write

# PgBouncer read connection

DB_READ_HOST=127.0.0.1
DB_READ_PORT=6432
DB_READ_DATABASE=wbs_read

# Direct PostgreSQL connection

DB_DIRECT_HOST=127.0.0.1
DB_DIRECT_PORT=5435
DB_DIRECT_DATABASE=wbsarathi_db

# Secondary PostgreSQL database

DB_SECONDARY_HOST=127.0.0.1
DB_SECONDARY_PORT=5435
DB_SECONDARY_DATABASE=wbard_db
DB_SECONDARY_USERNAME=postgres
DB_SECONDARY_PASSWORD=postgres

# Apache Kafka

KAFKA_BROKERS=localhost:9092
KAFKA_CONSUMER_GROUP_ID=wbard-sync-group

# Kafka business topics

KAFKA_SA_MASTER_TOPIC=wbsarathi.sa-master.events

---

2. Add in config > database.php:

---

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

'pgsql_secondary' => [

    'driver' => 'pgsql',

    'host' => env('DB_SECONDARY_HOST', '127.0.0.1'),
    'port' => env('DB_SECONDARY_PORT', '5435'),
    'database' => env('DB_SECONDARY_DATABASE', 'wbard_db'),

    'username' => env('DB_SECONDARY_USERNAME', 'postgres'),
    'password' => env('DB_SECONDARY_PASSWORD', ''),

    'charset' => env('DB_CHARSET', 'utf8'),
    'prefix' => '',
    'prefix_indexes' => true,
    'search_path' => 'public',
    'sslmode' => env('DB_SSLMODE', 'prefer'),

    'options' => [
        \PDO::ATTR_PERSISTENT => false,
    ],

],

3. Run: php artisan config:clear
4. Test connections:
   a. DB::connection('pgsql')->select('SELECT current_database()');
   b. DB::connection('pgsql')->selectFromWriteConnection('SELECT current_database()');
   c. DB::connection('pgsql_direct')->select('SELECT current_database()');
   d. DB::connection('pgsql_secondary')->select('SELECT current_database()');
5. No neen to change pgbouncer.ini

---

6. Install Kafka in Laravel: composer require mateusjunges/laravel-kafka

---

7. Publish Kafka: php artisan vendor:publish --tag=laravel-kafka-config
8. Create a new file 'kafka_topics.php' in 'config' folder and paste the following:
<?php
  return [
    'sa_master' => env(
    'KAFKA_SA_MASTER_TOPIC',
    'wbsarathi.sa-master.events'
    ),
  ];


9. Clear configuration cache: php artisan config:clear
10. Create a Kafka topic (need to create a new topic manually every time):
    a. cd /d C:\kafka
    b. bin\windows\kafka-topics.bat --create --topic wbsarathi.sa-master.events --bootstrap-server localhost:9092 --partitions 1 --replication-factor 1
    c. Verify if the topic is created: bin\windows\kafka-topics.bat --describe --topic wbsarathi.sa-master.events --bootstrap-server localhost:9092
11. Adding explicit casts to ensure that Kafka receives consistent Boolean and integer values (my table):

protected function casts(): array
{
return [

    'id' => 'integer',
    'is_parent' => 'boolean',
    'parent_id' => 'integer',
    'active' => 'boolean',
    'sort_order' => 'integer',

];
}

---

12. Create a reusable Kafka producer (Laravel service in App\Services (create folder if not there already, there's no artisan command to create service class)):

<?php

namespace App\Services;

use Illuminate\Support\Str;
use Junges\Kafka\Facades\Kafka;

class KafkaService
{
  public function publish(
    string $topic,
    string $event,
    string $key,
    array $data
  ): void {
    Kafka::publish(config('kafka.brokers'))
      ->onTopic($topic)
      ->withKafkaKey($key)
      ->withBodyKey('event_id', (string) Str::uuid())
      ->withBodyKey('event', $event)
      ->withBodyKey('version', 1)
      ->withBodyKey('source', 'wbsarathi')
      ->withBodyKey('timestamp', now()->toIso8601String())
      ->withBodyKey('data', $data)
      ->send();
  }
}

---

13. Create an observer: php artisan make:observer SaMasterObserver --model=SaMaster
