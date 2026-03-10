#!/bin/bash
/opt/mssql/bin/sqlservr &
pid=$!

echo "Waiting for SQL Server to start..."
for i in $(seq 1 60); do
    /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "DjStr0ng!Pass2024" -C -Q "SELECT 1" &>/dev/null && break
    sleep 2
done

echo "Running init.sql..."
/opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "DjStr0ng!Pass2024" -C -i /docker-entrypoint-initdb.d/init.sql

echo "SQL Server ready."
wait $pid
