FROM python:3.12-slim

RUN groupadd -r app && useradd -r -g app app

COPY requirements.txt /tmp/requirements.txt
RUN pip install --no-cache-dir -r /tmp/requirements.txt && rm /tmp/requirements.txt

COPY . /app
WORKDIR /app

USER app
EXPOSE 80

CMD ["gunicorn", "-b", "0.0.0.0:80", "-w", "2", "--timeout", "30", "-c", "gunicorn_config.py", "server:app"]
