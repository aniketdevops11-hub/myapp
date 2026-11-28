FROM python:3.11-slim
RUN apt-get update && apt-get upgrade -y && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir --upgrade pip && pip install --no-cache-dir -r requirements.txt && pip uninstall -y setuptools wheel && find /usr/local/lib/python3.11/site-packages/pip -name "bom.cdx.json" -delete
COPY . .
CMD ["python", "app.py"]
