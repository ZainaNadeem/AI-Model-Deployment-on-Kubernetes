import logging
from transformers import pipeline

logger = logging.getLogger(__name__)

class BERTSentimentModel:
    def __init__(self):
        logger.info("Downloading/loading BERT model...")
        # HuggingFace will download this automatically on first run (~440MB)
        # and cache it locally for all future runs
        self.pipeline = pipeline(
            task="sentiment-analysis",
            model="distilbert-base-uncased-finetuned-sst-2-english",
            device=-1,   # -1 = CPU (works on all Macs including M-series)
        )
        logger.info("BERT model ready.")

    def predict(self, text: str) -> tuple[str, float]:
        result = self.pipeline(text, truncation=True, max_length=512)[0]
        label = result["label"]           # "POSITIVE" or "NEGATIVE"
        confidence = round(result["score"], 4)
        return label, confidence

# Singleton — model loads once at startup, reused for every request
_instance = None

def get_model() -> BERTSentimentModel:
    global _instance
    if _instance is None:
        _instance = BERTSentimentModel()
    return _instance