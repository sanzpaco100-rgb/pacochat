FROM python:3.12-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY engine.py app.py ./
COPY static ./static
COPY playground ./playground
# Mount persistent storage at /data (docker run -v pacochat-data:/data, or a platform disk/volume).
# No VOLUME line: some hosts (Railway) refuse Dockerfiles that have one.
ENV HOST=0.0.0.0 PORT=8000 PACOCHAT_DATA=/data PYTHONUNBUFFERED=1
EXPOSE 8000
CMD ["python", "app.py"]
