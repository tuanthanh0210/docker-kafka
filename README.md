# Debezium Configuration Guide

## Overview

Debezium is an open-source distributed platform for change data capture (CDC). It captures row-level changes in databases and streams these changes to Kafka in real-time. This README provides a step-by-step guide for configuring Debezium with the PostgreSQL connector for monitoring multisig account events.

## Project Structure

This project contains the following files:
- `docker-compose.yaml` - Docker Compose configuration for Debezium, Kafka, and UI tools
- `rimosafe-multisig-connector.json` - Connector configuration for PostgreSQL
- `user-debezium.sql` - SQL script for creating a Debezium user with appropriate permissions
- `Makefile` - Contains commands to register the connector

## Prerequisites

- Docker and Docker Compose
- Access to your PostgreSQL database with appropriate permissions
- Basic knowledge of Kafka and CDC concepts

## Quick Start with Docker Compose

### 1. Start the Services

The `docker-compose.yaml` file in this project includes:
- Kafka (with KRaft mode)
- Kafka UI (accessible at http://localhost:8080)
- Debezium Connect
- Debezium UI (accessible at http://localhost:8084)

```bash
docker-compose up -d
```

### 2. Configure Database User

Execute the SQL commands in `user-debezium.sql` on your MySQL database to create a user with appropriate permissions:

```sql
-- Create user DEBEZIUM with password
CREATE USER 'DEBEZIUM'@'%' IDENTIFIED BY 'dK9#mP2$vL5nX8@jR4';

-- Grant SELECT permission on all tables (to read data)
GRANT SELECT ON *.* TO 'DEBEZIUM'@'%';

-- Grant REPLICATION SLAVE and REPLICATION CLIENT permissions (required to read binlog)
GRANT REPLICATION SLAVE, REPLICATION CLIENT ON *.* TO 'DEBEZIUM'@'%';

-- Grant RELOAD permission (required to perform FLUSH)
GRANT RELOAD ON *.* TO 'DEBEZIUM'@'%';

-- Grant SHOW DATABASES permission (to list databases)
GRANT SHOW DATABASES ON *.* TO 'DEBEZIUM'@'%';

-- Apply the privilege changes
FLUSH PRIVILEGES;
```

### 3. Register the PostgreSQL Connector

The project includes a specific connector configuration in `rimosafe-multisig-connector.json` for monitoring multisig account events:

```json
{
  "name": "rimosafe-multisig-connector",
  "config": {
    "connector.class": "io.debezium.connector.postgresql.PostgresConnector",
    "plugin.name": "pgoutput",
    "database.hostname": "10.148.161.3",
    "database.port": "5432",
    "database.user": "reader",
    "database.password": "1",
    "database.dbname": "indexer-mainnet-v2",
    "database.server.name": "kafka.postgres",
    "table.include.list": "public.events",
    "publication.autocreate.mode": "filtered",
    "slot.name": "debezium_slot",
    "topic.prefix": "kafka.postgres",
    "key.converter": "org.apache.kafka.connect.json.JsonConverter",
    "value.converter": "org.apache.kafka.connect.json.JsonConverter",
    "database.history.kafka.bootstrap.servers": "kafka:9092",
    "database.history.kafka.topic": "schema-changes.postgres",
    "decimal.handling.mode": "string",
    "time.precision.mode": "adaptive",
    "schema.include.list": "public",
    "tombstones.on.delete": "false",

    "transforms": "FilterEvents,RouteToRimoSafeMultisig",
    "transforms.FilterEvents.language": "jsr223.javascript",
    "transforms.FilterEvents.type": "io.debezium.transforms.Filter",
    "transforms.FilterEvents.condition": "value.get('after') != null && ['0x1::multisig_account::CreateTransactionEvent', '0x1::multisig_account::AddOwnersEvent', '0x1::multisig_account::RemoveOwnersEvent', '0x1::multisig_account::TransactionExecutionFailedEvent', '0x1::multisig_account::TransactionExecutionSucceededEvent', '0x1::multisig_account::ExecuteRejectedTransactionEvent', '0x1::multisig_account::VoteEvent'].indexOf(value.get('after').get('type')) >= 0",
    "transforms.RouteToRimoSafeMultisig.type": "org.apache.kafka.connect.transforms.RegexRouter",
    "transforms.RouteToRimoSafeMultisig.regex": ".*",
    "transforms.RouteToRimoSafeMultisig.replacement": "RimoSafe_Multisig"
  }
}
```

You can register the connector using the provided Makefile command:

```bash
make multisig
```

Or manually with curl:

```bash
curl -X POST http://localhost:8083/connectors -H "Content-Type: application/json" -d @rimosafe-multisig-connector.json | jq .
```

## Key Features of This Configuration

1. **Event Filtering**: The connector is configured to filter specific multisig account events using a JavaScript condition.

2. **Topic Routing**: All captured events are routed to a single Kafka topic named `RimoSafe_Multisig`.

3. **PostgreSQL Configuration**:
   - Uses the `pgoutput` plugin for logical replication
   - Creates a replication slot named `debezium_slot`
   - Monitors only the `public.events` table

## Monitoring Debezium

### Check Connector Status

```bash
curl -X GET http://localhost:8083/connectors/rimosafe-multisig-connector/status | jq
```

### List All Connectors

```bash
curl -X GET http://localhost:8083/connectors | jq
```

### Delete the Connector

```bash
curl -X DELETE http://localhost:8083/connectors/rimosafe-multisig-connector
```

## Consuming Change Events

Use a Kafka consumer to read the change events:

```bash
docker exec -it kafka /bin/kafka-console-consumer \
  --bootstrap-server kafka:9092 \
  --topic RimoSafe_Multisig \
  --from-beginning
```

Alternatively, you can use the Kafka UI at http://localhost:8080 to browse topics and messages.

## Troubleshooting

### Common Issues

1. **Connection Refused**: Ensure your PostgreSQL database is accessible from the Debezium Connect container.
2. **Authentication Failed**: Verify the database credentials in the connector configuration.
3. **Insufficient Privileges**: Check that the database user has the required permissions.
4. **Connector Not Starting**: Check the Kafka Connect logs:

```bash
docker logs debezium
```

### Viewing Connector Logs

```bash
curl -X GET http://localhost:8083/admin/loggers/io.debezium | jq
```

### Setting Log Level

The current configuration already sets the Debezium logging level to DEBUG in the docker-compose.yaml file:

```yaml
- DEBEZIUM_LOGGING_LEVEL=DEBUG
```

## Resources

- [Debezium Documentation](https://debezium.io/documentation/)
- [Debezium PostgreSQL Connector](https://debezium.io/documentation/reference/stable/connectors/postgresql.html)
- [Debezium Single Message Transforms](https://debezium.io/documentation/reference/stable/transformations/index.html)
