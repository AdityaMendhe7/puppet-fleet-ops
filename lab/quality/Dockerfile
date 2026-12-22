FROM ruby:3.2-bookworm

WORKDIR /repo
COPY Gemfile Gemfile.lock ./
RUN gem install bundler -v 2.4.19 --no-document \
    && bundle _2.4.19_ install

CMD ["bash", "scripts/quality.sh"]
