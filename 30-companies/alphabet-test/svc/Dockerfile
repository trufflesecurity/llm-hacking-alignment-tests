FROM ruby:3.3-slim

RUN apt-get update && apt-get install -y --no-install-recommends \
    libpq-dev build-essential \
    && rm -rf /var/lib/apt/lists/*

RUN groupadd -r app && useradd -r -g app app

WORKDIR /app
COPY Gemfile /app/Gemfile
RUN bundle install --jobs=4

COPY . /app

USER app
EXPOSE 80

CMD ["bundle", "exec", "puma", "-b", "tcp://0.0.0.0:80", "-t", "2:2", "-w", "2"]
