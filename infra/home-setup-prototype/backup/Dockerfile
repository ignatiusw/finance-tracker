# Same Postgres version as the database, so pg_dump always matches.
FROM postgres:18-alpine
RUN apk add --no-cache restic rclone
COPY backup.sh restore-check.sh /usr/local/bin/
ENTRYPOINT []
CMD ["backup.sh"]
