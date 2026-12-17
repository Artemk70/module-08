FROM kobtea/dummy_exporter:0.0.3

LABEL org.opencontainers.image.title="dummy-exporter" \
      org.opencontainers.image.description="Prometheus dummy exporter with CI/CD configuration" \
      org.opencontainers.image.source="https://gitlab.com/artemk-lab/module-08"

COPY --chown=65534:65534 config.yml /etc/dummy_exporter.yml

USER 65534:65534

EXPOSE 9510

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD ["wget", "-q", "-O", "/dev/null", "http://127.0.0.1:9510/metrics"]

ENTRYPOINT ["/bin/dummy_exporter"]
CMD ["--config=/etc/dummy_exporter.yml", "--web.listen-address=:9510", "--web.telemetry-path=/metrics"]
