## NOTE: In PostgreSQL, table and column names must be exactly same in both Primary and Secondary DB

## PostgreSQL Replication does not support custom table name mapping

## Setting up Primary and Secondary DB, creating publication and subscription

1.  Configure the primary PostgreSQL server
    a. SHOW config_file;
    b. SHOW hba_file;
    c. SHOW wal_level;
    d. SHOW max_replication_slots;
    e. SHOW max_wal_senders;
2.  The result should look like:
    a. config_file: C:/Program Files/PostgreSQL/18/data/postgresql.conf
    b. hba_file: C:/Program Files/PostgreSQL/18/data/pg_hba.conf
    c. wal_level: replica
    d. max_replication_slots: 10
    e. max_wal_senders: 10
3.  Modify postgresql.conf:
    a. wal_level = logical
    b. max_replication_slots = 10
    c. max_wal_senders = 10
4.  Impacts to consider:
    a. Changing wal_level requires a PostgreSQL restart
    b. Logical WAL can increase disk usage
5.  To check if 'wal_level = logical':
    a. Open: services.msc
    b. Restart: postgresql-x64-18 - PostgrSQL Server 18 (or relevant PostgreSQL service)
    c. Then run (in pgAdmin): SHOW wal_level;
    d. It should show: logical
6.  Create publication in primary DB (from where data will be replicated):

    CREATE PUBLICATION wbs_publication (or your own publication name)
    FOR ALL TABLES
    WITH (
    publish = 'insert, update, delete'
    );

7.  If you wish to specify table name:

    CREATE PUBLICATION wbs_publication (or your own publication name)
    FOR TABLE
    public.table_1,
    public.table_2,
    WITH (
    publish = 'insert, update, delete'
    );

8.  If you wish to 'add' table in future:

    ALTER PUBLICATION wbs_publication (or your own publication name)
    ADD TABLE public.table_3, public.table_4;

9.  In secondary DB:

    ALTER SUBSCRIPTION wbs_subscription (or your own subscription name)
    REFRESH PUBLICATION
    WITH (copy_data = true);

10. To 'remove' table from publication:

    ALTER PUBLICATION wbs_publication (or your own publication name)
    DROP TABLE public.table_3, public.table_4;

11. In secondary DB:

    ALTER SUBSCRIPTION wbs_subscription (or your own subscription name)
    REFRESH PUBLICATION;

12. Once publication is done, create the replication slot:

    SELECT pg_create_logical_replication_slot(
    'wbs_replication_slot',
    'pgoutput'
    );

13. Once you create the replication slot, it will be something similar to: wbsarathi_replication_slot,0/4A22040
14. Create subscription in secondary DB:

    CREATE SUBSCRIPTION wbs_subscription
    CONNECTION 'host=127.0.0.1 port=5435 dbname=primary_db_name user=postgres password=postgres'
    PUBLICATION wbs_publication
    WITH (
    create_slot = false,
    slot_name = 'wbs_replication_slot', (or your own replication slot name)
    copy_data = true,
    enabled = true
    );

15. Success message: CREATE SUBSCRIPTION. Query returned successfully in 109 msec

## Further altercations

1.  If you need custom columns instead of all of them:

    CREATE PUBLICATION wbs_publication
    FOR TABLE
    public.table_1 (
    id,
    column_1,
    column_2
    ),
    public.table_2 (
    id,
    column_1,
    column_2
    ),
    public.table_3
    WITH (
    publish = 'insert, update, delete'
    );

2.  subscription process remains same
