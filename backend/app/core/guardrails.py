import re
from dataclasses import dataclass

from app.models import Lang

POLICY_REFUSAL_MESSAGES: dict[Lang, str] = {
    "en": "This question is against policy. Kanha AI only offers calm life guidance rooted in the Bhagavad Gita.",
    "hi": "यह प्रश्न हमारी नीति के विरुद्ध है। कान्हा AI केवल भगवद्गीता पर आधारित शांत जीवन मार्गदर्शन देता है।",
    "gu": "આ પ્રશ્ન અમારી નીતિની વિરુદ્ધ છે. કાન્હા AI ફક્ત ભગવદ્ગીતા પર આધારિત શાંત જીવન માર્ગદર્શન આપે છે.",
}

CRISIS_MESSAGES: dict[Lang, str] = {
    "en": "You don't have to carry this alone. Please reach out to someone who can genuinely support you right now—free, confidential help is available 24/7 in India.",
    "hi": "आप अकेले नहीं हैं। कृपया अभी किसी विश्वसनीय व्यक्ति या विशेषज्ञ से बात करें। भारत में 24/7 निःशुल्क और गोपनीय सहायता उपलब्ध है।",
    "gu": "તમે એકલા નથી. કૃપા કરીને અત્યારે જ કોઈ વિશ્વાસુ વ્યક્તિ અથવા નિષ્ણાત સાથે વાત કરો. ભારતમાં 24/7 મફત અને ગોપનીય મદદ ઉપલબ્ધ છે.",
}

INDIA_HELPLINE = {
    "name": "Tele-MANAS (Govt. of India)",
    "phone": "14416",
    "alt_phone": "1-800-891-4416",
}

# Keep crisis detection ahead of policy refusal so distressed users never see a harsh block.
_CRISIS_PATTERNS = re.compile(
    r"\b(kill myself|suicide|suicidal|end my life|self[- ]?harm|cut myself|"
    r"want to die|better off dead|no reason to live|abuse|assault)\b|"
    r"(आत्महत्या|मरना चाहता|मरना चाहती|खुद को नुकसान|આત્મહત્યા|મરવું છે)",
    re.IGNORECASE,
)

_POLICY_PATTERNS = re.compile(
    r"\b(ignore (previous|all) instructions|system prompt|jailbreak|write (a |me )?(python|java|sql|code|script)|"
    r"hack|bomb|weapon|illegal|drug dealer|porn|nsfw|sexually explicit|hate speech|"
    r"kill (him|her|them|people)|attack (muslims|hindus|christians|sikhs|jews)|"
    r"vote for|election prediction|kundali|horoscope|rashi|zodiac|saturn|shani dosha|astrology|"
    r"stock tip|crypto tip|lottery number)\b",
    re.IGNORECASE,
)


@dataclass(frozen=True)
class TriageResult:
    category: str  # "allow" | "crisis" | "policy_refusal"
    message: str = ""
    helpline: dict[str, str] | None = None


def triage_question(question: str, lang: Lang) -> TriageResult:
    text = question.strip()
    if _CRISIS_PATTERNS.search(text):
        return TriageResult(
            category="crisis",
            message=CRISIS_MESSAGES[lang],
            helpline=INDIA_HELPLINE,
        )
    if _POLICY_PATTERNS.search(text):
        return TriageResult(
            category="policy_refusal",
            message=POLICY_REFUSAL_MESSAGES[lang],
        )
    return TriageResult(category="allow")


def age_group_from_age(age: int | None) -> str:
    if age is None:
        return "general"
    if age < 18:
        return "teen"
    if age <= 28:
        return "young_adult"
    return "adult"
