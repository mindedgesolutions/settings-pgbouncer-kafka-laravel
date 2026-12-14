## Install / Upgrade Java

1. Run PowerShell as Admin
2. Run: winget install --id EclipseAdoptium.Temurin.25.JDK -e
3. Update environment variables
4. Path will be most likely: C:\Program Files\Java\jdk-25
5. If you installed Temurin, it should be: C:\Program Files\Eclipse Adoptium\jdk-25.0.5.10002-hotspot
6. Verify version: java --version
7. Likely result:
   openjdk 25.0.5.1 2026-11-17 LTS
   OpenJDK Runtime Environment Temurin-25.0.5.1+2 (build 25.0.5.1+2-LTS)
   OpenJDK 64-Bit Server VM Temurin-25.0.5.1+2 (build 25.0.5.1+2-LTS, mixed mode, sharing)

## Install Kafka

1. Download the binary distribution (kafka_2.13-4.4.0.tgz) from: https://kafka.apache.org/community/downloads/
2. Create folder: C:\kafka
3. Put extracted contents here

## Configuring Kafka

1. Open: C:\kafka\config\server.properties
2. Change 'log.dirs=/tmp/kraft-combined-logs' to 'log.dirs=C:/kafka/data'

## Generating Kafka cluster ID

1. cd C:\kafka
2. Open CMD and run: bin\windows\kafka-storage.bat random-uuid
   2.1. If there is an error (The system cannot find the path specified), run CMD (from anywhere)
   2.2. Run: cd /d C:\kafka
   2.3. Run: dir bin\windows\kafka-storage.bat
   2.4. This should return file information
   2.5. Check Java version (java --version) and then run: where java
   2.6. Run: echo %JAVA_HOME%
   2.7. Run: dir "%JAVA_HOME%\bin\java.exe"
   2.8. If you don't see the path information, check on web
3. This should generate Kafka cluster ID (e.g OEF_NT4ITYaZJ0pAR06ZgA)
4. Then run: bin\windows\kafka-storage.bat format --standalone -t OEF_NT4ITYaZJ0pAR06ZgA -c config\server.properties
5. This will create the storage
6. Start Kafka: bin\windows\kafka-server-start.bat config\server.properties
   6.1. If error: 'wmic' is not recognized as an internal or external command, operable program or batch file.
   6.2. Run: set "KAFKA_HEAP_OPTS=-Xms1G -Xmx1G"
   6.3. Run: bin\windows\kafka-server-start.bat config\server.properties
   6.4. In the last line you should see: Kafka Server started (kafka.server.KafkaRaftServer)

## Creating Kafka topic, testing Kafka producer and Kafka consumer

1. To create topic, run: bin\windows\kafka-topics.bat --create --topic test-topic --bootstrap-server localhost:9092 --partitions 3 --replication-factor 1
2. Success message: Created topic test-topic
3. To check available options / topics, run: bin\windows\kafka-topics.bat --list --bootstrap-server localhost:9092
4. Result: test-topic
5. To test Kafka producer, run: bin\windows\kafka-console-producer.bat --topic test-topic --bootstrap-server localhost:9092
6. Then type 'Hello world' > press Enter
7. 'Hello Kafka' > press Enter
8. 'Hello from Laravel' > press Enter
9. To test Kafka consumer, run: bin\windows\kafka-console-consumer.bat --topic test-topic --from-beginning --bootstrap-server localhost:9092
10. And you'll see the messages from Producer

## Start Kafka easily

1. Create a batch file inside C:\kafka (name it start-kafka.bat)
2. Paste the following contents:

   @echo off
   title Kafka Server

   cd /d C:\kafka

   REM Remove read-only attribute from obsolete metadata snapshots
   if exist "data\_\_cluster_metadata-0\*.checkpoint.deleted" (
   echo Removing read-only attributes from obsolete snapshots...
   attrib -R "data\_\_cluster_metadata-0\*.checkpoint.deleted"
   )

   set "KAFKA_HEAP_OPTS=-Xms1G -Xmx1G"

   echo Starting Kafka Server...
   echo.

   call bin\windows\kafka-server-start.bat config\server.properties

   echo.
   echo Kafka stopped with exit code: %ERRORLEVEL%
   pause

3. Start Kafka by double-clicking this file 4. To stop Kafka press: Ctrl + C

## PHP Kafka extension installation

\*\*\* Kafka is not compatible with PHP 8.6. Download and install PHP 8.5.13 \*\*\*

1. Download '8.5 Non Thread Safe (NTS) x64' from: https://pecl.php.net/package/rdkafka/6.0.5/windows?utm_source=chatgpt.com
2. Extract
3. Copy 'php_rdkafka.dll' to: C:\php\php-8.5.13\ext <!-- Or where ever the PHP 8.5 is stored -->
4. Copy 'librdkafka.dll' and any required supporting DLLs to: C:\php\php-8.5.13 <!-- Or where ever the PHP 8.5 is stored -->
5. Add 'extension=rdkafka' to php.ini (PHP 8.5.13)
6. To enable the extension:
   a. Open CMD
   b. Run: C:\php\php-8.5.13\php.exe --ri rdkafka <!-- Or where ever the PHP 8.5 is stored -->
   c. Success message:
   rdkafka

   rdkafka support => enabled
   version => 6.0.5
   build date => Nov 22 2025 10:23:21
   librdkafka version (runtime) => 2.12.1
   librdkafka version (build) => 2.12.1.255
