import time
import logging
from contextlib import asynccontextmanager
from fastapi import FastAPI, HTTPException
from app.schemas import PredictRequest, PredictResponse
from app.model import get_model

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

@asynccontextmanager
async def lifespan(app: FastAPI):
    # Runs once when the server starts - loads BERT before accepting any requests
    logger.info("Starting up — loading model...")
    get_model()
    logger.info("Startup complete. Ready to serve.")
    yield   # Everything after yield runs on shutdown

app = FastAPI(title="BERT Sentiment Analysis API", lifespan=lifespan)

@app.get("/health")
def health():
    """
    Kubernetes calls this endpoint to check if the pod is alive.
    If this returns 200, K8s considers the pod healthy.
    """
    return {"status": "ok"}

@app.post("/predict", response_model=PredictResponse)
def predict(request: PredictRequest):
    model = get_model()
    try:
        start = time.perf_counter()
        label, confidence = model.predict(request.text)
        latency_ms = round((time.perf_counter() - start) * 1000, 2)
        return PredictResponse(
            label=label,
            confidence=confidence,
            latency_ms=latency_ms,
        )
    except Exception as e:
        logger.error(f"Prediction failed: {e}")
        raise HTTPException(status_code=500, detail="Inference failed")