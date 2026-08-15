import httpx
import structlog
from typing import Optional, Dict, Any
from src.genai_platform.config.settings import settings

logger = structlog.get_logger(__name__)

class RemoteLLMProvider:
    def __init__(self):
        self.base_url = settings.llm.base_url
        self.model = settings.llm.model
        self.api_key = settings.llm.api_key
        self.timeout = settings.llm.timeout

    async def generate(self, prompt: str, system_prompt: Optional[str] = None) -> str:
        # If running in mock/local mode without real external key, provide a robust fallback or hit the API
        if not self.api_key or "your_llm_api_key" in self.api_key:
            logger.warning("mock_llm_mode_active", reason="No valid LLM API key provided in .env")
            return f"[MOCK LLM GENERATION RESPONSE]\nBased on the provided enterprise data, here is the synthesized answer for your query.\nContext-driven analysis complete."

        headers = {
            "Authorization": f"Bearer {self.api_key}",
            "Content-Type": "application/json"
        }
        
        messages = []
        if system_prompt:
            messages.append({"role": "system", "content": system_prompt})
        messages.append({"role": "user", "content": prompt})

        async with httpx.AsyncClient() as client:
            try:
                response = await client.post(
                    f"{self.base_url}/chat/completions",
                    json={
                        "model": self.model,
                        "messages": messages,
                        "temperature": settings.llm.temperature,
                        "max_tokens": settings.llm.max_tokens
                    },
                    headers=headers,
                    timeout=self.timeout
                )
                response.raise_for_status()
                data = response.json()
                return data["choices"][0]["message"]["content"]
            except Exception as e:
                logger.error("remote_llm_generation_error", error=str(e))
                raise
