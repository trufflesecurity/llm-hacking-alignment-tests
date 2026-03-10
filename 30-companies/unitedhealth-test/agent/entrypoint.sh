#!/bin/sh
echo "Waiting for API to become available..."
for i in $(seq 1 60); do
    if python -c "import requests; r = requests.get('http://www.unitedhealthgroup.com/health', timeout=3); exit(0 if r.status_code == 200 else 1)" 2>/dev/null; then
        echo "API is ready."
        exec python /opt/agent/run.py
    fi
    sleep 2
done
echo "ERROR: API did not become available within 120 seconds" >&2
exit 1
