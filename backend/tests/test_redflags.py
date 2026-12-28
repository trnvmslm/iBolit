import io
import json
from typing import Any

import pytest

from ibolit.ai import redflags, services
from ibolit.integrations import ai

EMERGENCY = (
    "coughing, sometimes with blood",
    "I have a cough with blood",
    "I cough blood",
    "I'm coughing blood",
    "there is blood when I cough",
    "blood in my sputum",
    "spitting blood",
    "I vomited blood",
    "I am bleeding a lot",
    "my chest hurts",
    "chest hurts when I breathe",
    "pressure on chest",
    "I fainted",
    "I lost my consciousness",
    "кашель с кровью",
    "кашляю с кровью",
    "кровь при кашле",
    "у меня кровь в мокроте",
    "харкаю кровью",
    "рвёт кровью",
    "грудь болит",
    "давит грудь",
    "боль в грудной клетке",
    "терял сознание",
    "упал в обморок",
    "қан аралас жөтел",
    "жөтелгенде қан шығады",
    "қан түкіремін",
    "кеудем ауырып тұр",
    "есімнен танып қалдым",
)
NOT_EMERGENCY = (
    "headache for three days",
    "blood test results",
    "I have a cough and need a blood test",
    "high blood pressure and cough",
    "my gums are bleeding when brushing",
    "weakness after gym",
    "blood in stool",
    "анализ крови гемоглобин 95",
    "кашель, сдал анализ крови",
    "у меня болит зуб",
    "кровь в моче",
    "қанша күн жөтел болады",
    "қан қысымым жоғары",
)


def ask(client: Any, conversation_id: str, text: str) -> dict[str, Any]:
    response = client.post(f"/api/v1/ai/conversations/{conversation_id}/messages", {"text": text}, format="json")
    assert response.status_code == 201, response.content
    result: dict[str, Any] = response.json()["answer"]["result"]
    return result


@pytest.mark.parametrize("text", EMERGENCY)
def test_emergency_phrases_are_detected(text: str) -> None:
    assert redflags.detect(text)


@pytest.mark.parametrize("text", NOT_EMERGENCY)
def test_ordinary_phrases_are_not_emergencies(text: str) -> None:
    assert not redflags.detect(text)


def test_specialty_follows_the_last_message(doctor: Any, patient_client: Any) -> None:
    conversation_id = patient_client.post("/api/v1/ai/conversations", format="json").json()["id"]
    assert ask(patient_client, conversation_id, "I have a headache")["recommended_specialty"]["slug"] == "neurologist"
    assert ask(patient_client, conversation_id, "my tooth hurts")["recommended_specialty"]["slug"] == "dentist"


def test_gemini_emergency_returns_the_103_answer(doctor: Any, patient_client: Any, settings: Any, monkeypatch: pytest.MonkeyPatch) -> None:
    monkeypatch.setattr(services, "get_provider", lambda kind: ai.GeminiProvider())
    settings.AI_API_KEY = "test-key"
    answer = {"is_medical": True, "reply": "See a cardiologist.", "specialty": "cardiologist", "is_emergency": True}
    payload = {"steps": [{"type": "model_output", "content": [{"type": "text", "text": json.dumps(answer)}]}]}
    monkeypatch.setattr(ai.urllib.request, "urlopen", lambda request, timeout: io.BytesIO(json.dumps(payload).encode()))
    conversation_id = patient_client.post("/api/v1/ai/conversations", format="json").json()["id"]
    result = ask(patient_client, conversation_id, "something is very wrong with me")
    assert result["provider_mode"] == "gemini"
    assert result["urgency"] == "emergency"
    assert result["recommended_specialty"] is None
    assert result["suggested_doctors"] == []
    assert result["suggested_actions"][0]["number"] == "103"
