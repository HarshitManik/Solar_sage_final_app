FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1

WORKDIR /app

# Needed for onnxruntime (OpenMP)
RUN apt-get update && apt-get install -y --no-install-recommends libgomp1 curl \
    && rm -rf /var/lib/apt/lists/*

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy only the API code + model
COPY service ./service

# Optional: make a place for uploads
RUN mkdir -p /app/uploads

EXPOSE 8000
CMD ["uvicorn","service.app:app","--host","0.0.0.0","--port","8000"]
