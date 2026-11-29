FROM ubuntu:24.04
ARG SEED
RUN echo "$SEED" > /seed && head -c 104857600 /dev/urandom > /payload && sha256sum /payload > /payload.sha256
