#!/bin/bash

# Simple healthcheck: verify Kubernetes ingress responds
if curl -sf http://localhost:8080/health >/dev/null; then
    echo "OK"
    exit 0
fi

# Retry alternative path (FastAPI root)
if curl -sf http://localhost:8080/users >/dev/null; then
    echo "OK"
    exit 0
fi

exit 1
