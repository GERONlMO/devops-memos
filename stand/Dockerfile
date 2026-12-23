FROM postgres:18
COPY deps/*.deb /tmp/deps/
RUN dpkg -i /tmp/deps/*.deb && install -d -m 750 -o postgres -g postgres /var/lib/pgbackrest
COPY pgbackrest.conf /etc/pgbackrest/pgbackrest.conf
ENV PGBACKREST_STANZA=course
