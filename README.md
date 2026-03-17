# AI Model Deployment on Kubernetes

A production-style ML inference service serving a BERT sentiment analysis model
at scale using FastAPI, Docker, and Kubernetes.

<img width="587" height="69" alt="image" src="https://github.com/user-attachments/assets/a113907c-2c2b-4ded-91a1-af8643f484b8" />


## Features
- REST API with full input validation - rejects malformed or empty requests
- BERT model loaded once at startup and reused across all requests (singleton pattern)
- Multi-stage Docker build - lean image with model baked in at build time
- 3 Kubernetes replicas behind a LoadBalancer for high availability
- Zero-downtime rolling deployments - new pods start before old ones stop
- Horizontal Pod Autoscaler - scales from 3 to 10 pods based on CPU and memory
- Automated deploy script - single command builds, deploys, verifies, and auto-rollbacks on failure
- Health endpoint for Kubernetes liveness and readiness probes

## Technologies
- **Python 3.11:**
  - Core programming language used to build the inference service.
  - Provides the runtime environment inside the Docker container.

- **FastAPI:**
  - Modern Python web framework used to build the REST API.
  - Handles request routing, input validation, and response serialization.
  - Auto-generates interactive API documentation at `/docs`.

- **Pydantic:**
  - Data validation library integrated with FastAPI.
  - Validates all incoming requests — rejects empty text or inputs exceeding 512 characters.

- **PyTorch:**
  - Deep learning framework used to run the BERT model.
  - Handles tensor operations and model inference on CPU.

- **HuggingFace Transformers:**
  - Provides the pre-trained DistilBERT model fine-tuned for sentiment analysis.
  - Model is downloaded once and baked into the Docker image at build time.

- **Docker:**
  - Containerizes the entire application including the model, dependencies, and runtime.
  - Multi-stage build keeps the final image lean and production-ready.

- **Kubernetes:**
  - Orchestrates 3 replicas of the container across the cluster.
  - Manages rolling deployments, health checks, and automatic pod restarts.

- **Horizontal Pod Autoscaler (HPA):**
  - Monitors CPU and memory usage across pods.
  - Automatically scales replicas from 3 up to 10 under peak traffic.

- **Bash:**
  - Automates the full release pipeline — build, load, deploy, verify, and rollback.
  - Eliminates all manual steps required to ship a new version.
    
## Project Structure
```
ml-inference/
├── app/
│   ├── main.py          # FastAPI app, lifespan, endpoints
│   ├── model.py         # BERT model wrapper and singleton loader
│   └── schemas.py       # Pydantic request/response validation
├── k8s/
│   ├── deployment.yaml  # 3 replicas, rolling update strategy
│   ├── service.yaml     # LoadBalancer service
│   └── hpa.yaml         # Autoscaling policy
├── scripts/
│   └── deploy.sh        # Automated build, deploy, verify pipeline
├── Dockerfile           # Multi-stage build with baked-in model
└── requirements.txt
```

## Quick Start

### Run locally
```bash
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload --port 8000
```

### Run with Docker
```bash
docker build -t ml-inference:latest .
docker run -p 8000:8000 ml-inference:latest
```

### Deploy to Kubernetes
```bash
minikube start --driver=docker --memory=4096 --cpus=2
minikube image load ml-inference:latest
kubectl apply -f k8s/
minikube service ml-inference-svc --url
```

### Automated deploy
```bash
./scripts/deploy.sh
```

## API

### Health check
```
GET /health
→ {"status": "ok"}
```

### Predict sentiment
```
POST /predict
{"text": "This product is absolutely amazing!"}
→ {"label": "POSITIVE", "confidence": 0.9999, "latency_ms": 42.3}
```

### Validation
- Empty text → 422 Unprocessable Entity
- Text over 512 characters → 422 Unprocessable Entity
