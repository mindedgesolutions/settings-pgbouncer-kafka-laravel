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
KAFKA_COMPRESSION_TYPE=none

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

---

8. Create a new file 'kafka_topics.php' in 'config' folder and paste the following:

return [
'sa_master' => env('KAFKA_SA_MASTER_TOPIC', 'wbsarathi.sa-master.events'),
];

---

9. Clear configuration cache: php artisan config:clear
10. Create a Kafka topic (need to create a new topic manually every time):

    a. cd /d C:\kafka
    b. bin\windows\kafka-topics.bat --create --topic wbsarathi.sa-master.events --bootstrap-server localhost:9092 --partitions 1 --replication-factor 1
    c. Verify if the topic is created: bin\windows\kafka-topics.bat --describe --topic wbsarathi.sa-master.events --bootstrap-server localhost:9092

11. Adding explicit casts to ensure that Kafka receives consistent Boolean and integer values (my table) (optional):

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

class SaMasterObserver
{

    public function created(SaMaster $record): void
    {

        $this->publish('SaMasterCreated', $record);

    }

    // -----------------

    public function updated(SaMaster $record): void
    {
        $event = $record->wasChanged('active')
            ? 'SaMasterStatusChanged'
            : 'SaMasterUpdated';

        $this->publish($event, $record);
    }

    // -----------------

    private function publish(string $event, SaMaster $record): void
    {
        try {
            $record->refresh();

            app(KafkaService::class)->publish(
                topic: config('kafka_topics.sa_master'),
                event: $event,
                key: (string) $record->getKey(),
                data: [
                    'id' => $record->id,
                    'is_parent' => $record->is_parent,
                    'name' => $record->name,
                    'slug' => $record->slug,
                    'parent_id' => $record->parent_id,
                    'board_name' => $record->board_name,
                    'board_code' => $record->board_code,
                    'active' => $record->active,
                    'sort_order' => $record->sort_order,
                    'created_at' => $record->getRawOriginal('created_at'),
                    'updated_at' => $record->getRawOriginal('updated_at'),
                ]
            );
        } catch (\Throwable $th) {
            Log::error('SaMaster Kafka publishing failed', [
                'event' => $event,
                'record_id' => $record->getKey(),
                'exception' => $th,
            ]);
        }
    }

}

---

14. Why create observer? So that your controller methods does not have to contain any Kafka-specific code
15. There is a catch. Kafka uses `librdkafka` for compression in Windows. Where as Laravel uses Snappy.
16. Fix:
    a. Change 'compression' in config/kafka.php: 'compression' => env('KAFKA_COMPRESSION_TYPE', 'none')
    b. Laravel .env is already taken care of
17. Restart your Laravel development server and any running Laravel Kafka consumers

---

18. Create a Kafka consumer in Laravel project: php artisan kafka:consume-sa-master (and put the below code)

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Junges\Kafka\Facades\Kafka;
use Junges\Kafka\Contracts\ConsumerMessage;
use Junges\Kafka\Contracts\MessageConsumer;

class ConsumeSaMasterEvents extends Command
{

    protected $signature = 'kafka:consume-sa-master';

    protected $description =
    'Synchronize SaMaster records to WBARD database';

    public function handle()
    {

        $this->info('Kafka consumer started.');
        $this->info('Waiting for SaMaster events...');

        $consumer = Kafka::consumer([
            config('kafka_topics.sa_master')
        ])
            ->withBrokers(config('kafka.brokers'))
            ->withConsumerGroupId('wbard-sync-group')
            ->withOptions([
                'auto.offset.reset' => 'earliest',
            ])
            ->withManualCommit()
            ->stopOnFailure()
            ->withHandler(
                function (
                    ConsumerMessage $message,
                    MessageConsumer $consumer
                ) {
                    $body = $message->getBody();

                    try {
                        $this->synchronize($body);

                        $consumer->commit($message);

                        $this->info(sprintf(
                            '[%s] %s | Record ID: %s | Synchronized',
                            now()->toDateTimeString(),
                            $body['event'],
                            $body['data']['id']
                        ));
                    } catch (\Throwable $th) {
                        Log::error('WBARD synchronization failed', [
                            'event_id' => $body['event_id'] ?? null,
                            'record_id' => $body['data']['id'] ?? null,
                            'exception' => $th,
                        ]);

                        $this->error($th->getMessage());

                        throw $th;
                    }
                }
            )->build();

        $consumer->consume();

        return self::SUCCESS;
    }

    private function synchronize(array $body): void
    {

        if (($body['source'] ?? null) !== 'wbsarathi') {
            throw new \RuntimeException(
                'Invalid event source.'
            );
        }

        if (($body['version'] ?? null) !== 1) {
            throw new \RuntimeException(
                'Unsupported event version.'
            );
        }

        if (!in_array($body['event'] ?? null, [
            'SaMasterCreated',
            'SaMasterUpdated',
            'SaMasterStatusChanged',
        ], true)) {
            throw new \RuntimeException(
                'Unsupported event type.'
            );
        }

        $data = $body['data'];

        $db = DB::connection('pgsql_secondary');

        $db->transaction(function () use ($db, $data) {
            $db->table('ard_masters')->upsert([
                [
                    'id' => $data['id'],
                    'is_parent' => $data['is_parent'],
                    'name' => $data['name'],
                    'slug' => $data['slug'],
                    'parent_id' => $data['parent_id'],
                    'board_name' => $data['board_name'],
                    'board_code' => $data['board_code'],
                    'active' => $data['active'],
                    'sort_order' => $data['sort_order'],
                    'created_at' => $data['created_at'],
                    'updated_at' => $data['updated_at'],
                ]
            ], ['id'], [
                'is_parent',
                'name',
                'slug',
                'parent_id',
                'board_name',
                'board_code',
                'active',
                'sort_order',
                'created_at',
                'updated_at',
            ]);
        }, 3);
    }

}

---

19. Open a CMD from Laravel project and run: php artisan kafka:consume-sa-master
20. Keep this consumer command running. This will sync previously queued data and insert / update / delete current and future data

---

NOTE: If you have to stop the consumer, you need to run it again for Kafka to work: php artisan kafka:consume-sa-master

---
