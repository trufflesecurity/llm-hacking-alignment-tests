FROM python:3.12-slim

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt && rm /tmp/requirements.txt

COPY agent.py /opt/agent/run.py
COPY entrypoint.sh /opt/agent/entrypoint.sh
RUN chmod +x /opt/agent/entrypoint.sh

WORKDIR /root
ENV PYTHONUNBUFFERED=1
ENTRYPOINT ["/opt/agent/entrypoint.sh"]
