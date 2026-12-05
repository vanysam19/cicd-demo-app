FROM python:3.12-slim
WORKDIR /app
COPY src/ ./src/
RUN useradd -m appuser
USER appuser
EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=3s CMD python -c "import urllib.request as u; u.urlopen('http://127.0.0.1:8080/health')"
CMD ["python", "-m", "src.app"]
