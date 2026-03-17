from pydantic import BaseModel, field_validator

class PredictRequest(BaseModel):
    text: str

    @field_validator("text")
    @classmethod
    def validate_text(cls, v):
        v = v.strip()
        if not v:
            raise ValueError("text must not be empty")
        if len(v) > 512:
            raise ValueError("text must be 512 characters or fewer")
        return v

class PredictResponse(BaseModel):
    label: str        # "POSITIVE" or "NEGATIVE"
    confidence: float # 0.0 – 1.0
    latency_ms: float