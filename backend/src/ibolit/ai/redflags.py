"""Deterministic red-flag engine."""

from __future__ import annotations

import re
from dataclasses import dataclass

KAZAKH_FOLD = str.maketrans({"ә": "а", "ғ": "г", "қ": "к", "ң": "н", "ө": "о", "ұ": "у", "ү": "у", "һ": "х", "і": "и", "ё": "е"})
_NON_WORD = re.compile(r"[^\w]+", re.UNICODE)


def normalize(text: str) -> str:
    folded = text.casefold().translate(KAZAKH_FOLD)
    return " " + _NON_WORD.sub(" ", folded).strip() + " "


@dataclass(frozen=True)
class RedFlagRule:
    id: str
    label: str
    patterns: tuple[str, ...]


RULES: tuple[RedFlagRule, ...] = (
    RedFlagRule("sudden_severe_headache", "Sudden severe headache", (
        "sudden severe headache", "severe sudden headache", "worst headache", "thunderclap", "sudden headache",
        "head is exploding", "worst pain of my life",
        "внезапная сильная головная боль", "внезапно сильно болит голова", "резкая головная боль", "сильнейшая головная боль",
        "резко заболела голова", "голова раскалывается",
        "кенеттен катты бас ауыру", "басым кенеттен катты ауырды", "басым катты ауырып кетти",
    )),
    RedFlagRule("stroke_signs", "Sudden weakness, numbness or speech problems", (
        "sudden weakness", "weakness on one side", "one side of my body", "face drooping", "face is drooping", "drooping face",
        "slurred speech", "cant speak", "can't speak", "cannot speak", "trouble speaking", "numbness on one side",
        "arm went numb", "cant move my arm", "can't move my arm", "suddenly weak",
        "weakness in one", "weakness in my left", "weakness in my right",
        "внезапная слабость", "слабость в руке", "онемела половина", "онемение половины", "перекосило лицо", "лицо перекосило",
        "невнятная речь", "не могу говорить", "отнялась рука", "отнялась нога",
        "внезапно появилась слабость", "резкая слабость", "слабость в ноге", "слабость в правой", "слабость в левой", "слабость в одной",
        "слабость с одной стороны",
        "кенеттен алсиздик", "бетим кисайып", "бети кисайды", "сойлей алмаймын", "колым жансызданды",
    )),
    RedFlagRule("fainting", "Fainting or loss of consciousness", (
        "faint", "fainted", "fainting", "passed out", "pass out", "lost consciousness", "unconscious", "blacked out",
        "обморок", "потерял сознание", "потеряла сознание", "без сознания", "упал в обморок", "упала в обморок", "теряю сознание",
        "есинен танды", "есимнен тандым", "талып калдым", "талып калды", "есин жогалтты",
    )),
    RedFlagRule("chest_pain", "Chest pain or pressure", (
        "chest pain", "pain in my chest", "pain in the chest", "chest tightness", "tight chest", "pressure in my chest",
        "chest pressure", "heart attack", "crushing chest",
        "боль в груди", "болит в груди", "болит грудь", "давит в груди", "жжение в груди", "сердечный приступ", "инфаркт",
        "кеуде ауырады", "кеудем ауырады", "кеудем кысып", "журек талмасы", "инфаркт",
    )),
    RedFlagRule("breathing", "Severe shortness of breath", (
        "shortness of breath", "short of breath", "cant breathe", "can't breathe", "cannot breathe", "difficulty breathing",
        "trouble breathing", "struggling to breathe", "choking", "gasping",
        "не могу дышать", "задыхаюсь", "одышка", "трудно дышать", "нечем дышать", "удушье",
        "дем ала алмаймын", "тыныс ала алмаймын", "тунщыгып", "тұншығып", "демикпе",
    )),
    RedFlagRule("suicidal", "Thoughts of suicide or self-harm", (
        "suicide", "suicidal", "kill myself", "end my life", "want to die", "self harm", "self-harm", "hurt myself",
        "dont want to live", "don't want to live",
        "суицид", "покончить с собой", "хочу умереть", "убить себя", "навредить себе", "не хочу жить", "покончу с собой",
        "озимди олтиргим", "омир сургим келмейди", "озиме кол жумсау", "олгим келеди",
    )),
    RedFlagRule("severe_bleeding", "Heavy bleeding", (
        "heavy bleeding", "bleeding wont stop", "bleeding won't stop", "vomiting blood", "coughing up blood", "blood in vomit",
        "сильное кровотечение", "кровь не останавливается", "рвота с кровью", "кашляю кровью",
        "кан токтамай", "катты кан кету", "кан куса",
    )),
    RedFlagRule("seizure", "Seizure", (
        "seizure", "convulsion", "convulsions", "fitting",
        "судороги", "припадок", "эпилептический",
        "курысу", "курысып", "талма",
    )),
    RedFlagRule("anaphylaxis", "Severe allergic reaction", (
        "throat swelling", "throat is swelling", "swollen throat", "anaphylaxis", "anaphylactic", "severe allergic reaction",
        "tongue swelling", "lips swelling",
        "отек горла", "отёк горла", "опухло горло", "анафилак", "сильная аллергическая реакция", "отекает язык",
        "тамагым исип", "тамак исти", "анафилаксия",
    )),
    RedFlagRule("overdose_poisoning", "Overdose or poisoning", (
        "overdose", "overdosed", "poisoning", "poisoned", "swallowed pills", "took too many pills",
        "передозировка", "отравление", "отравился", "отравилась", "выпил таблетки",
        "уланып", "уланды", "дари артык ишип",
    )),
)

_COMPILED: tuple[tuple[RedFlagRule, tuple[str, ...]], ...] = tuple(
    (rule, tuple(normalize(p).strip() for p in rule.patterns)) for rule in RULES
)


_SAFE_EXPRESSIONS = re.compile(
    r"(?<= )(?:blood (?:test|pressure|sugar|count)\w*|анализ\w* крови|давлени\w* крови|групп\w* крови|кан (?:талдау|кысым)\w*)(?= )"
)


def _words(*alternatives: str) -> re.Pattern[str]:
    return re.compile(rf"(?<= )(?:{'|'.join(alternatives)})(?= )")


_BLOOD = _words("blood", "bloody", "кровь|крови|кровью", r"кровав\w*", r"кровохарк\w*", "кан|канды|каны|каным|канмен")
_COUGH_OR_VOMIT = _words(
    r"cough\w*", "sputum|phlegm|mucus", r"spit\w*|spat", r"vomit\w*", "throw up|threw up|throwing up",
    r"кашл\w*|кашел\w*", r"мокрот\w*", r"рвот\w*|рвет|рвало|вырвало", r"плева\w*|плюю|плюе\w*|сплев\w*|сплюн\w*", r"\w*харка\w*",
    r"жотел\w*", r"какырык\w*", r"кусу\w*|кусып|кустым|кусамын|кусады", r"тукир\w*",
)
_BLEEDING = _words(
    r"bleed\w*|bled", r"кровотеч\w*|кровоточ\w*|кровит", "кровь идет|идет кровь|кровь течет|течет кровь",
    r"кан (?:кет|аг)\w*", r"кана(?:п|й|у)\w*",
)
_HEAVY = _words(
    r"lots?|heavy|heavily|severe|severely|badly|profuse\w*|nonstop", r"(?:wont|won t|doesn t|does not|not|can t|cannot) stop\w*",
    r"сильн\w*|много|обильн\w*", r"не (?:останавлива|останов|прекраща)\w*", r"катты|коп|токтама\w*",
)
_CHEST = _words("chest", r"груд(?:ь|и|ью)", r"грудн\w* клетк\w*", r"кеуде\w*|кокире[кг]\w*")
_CHEST_PAIN = _words(
    r"hurt\w*|pain\w*|ach(?:e|es|ing)", r"press(?:ure|ing|es)", r"tight\w*|squeez\w*|crush\w*", r"burn\w*",
    r"боль|боли|болью|болит|болят|болел\w*", r"дав(?:ит|ило|ящ\w*)|сдавлива\w*", r"жжет|жгло|жжени\w*", r"сжима\w*|сжало",
    r"ауыр\w*", r"кыс(?:ып|ады|ыла|ылы)\w*", "ашып|ашиды|куйдирип",
)
_LOSS = _words(r"lost|los(?:e|es|ing|s)", r"(?:по)?теря\w*", r"тан(?:ып|ды|дым|ган|у)", r"жогалт\w*|айырыл\w*")
_CONSCIOUSNESS = _words("consciousness", r"сознани\w*", r"есим\w*|есин\w*|естен")

_COMBINATIONS: tuple[tuple[str, re.Pattern[str], re.Pattern[str]], ...] = (
    ("severe_bleeding", _BLOOD, _COUGH_OR_VOMIT),
    ("severe_bleeding", _BLEEDING, _HEAVY),
    ("chest_pain", _CHEST, _CHEST_PAIN),
    ("fainting", _LOSS, _CONSCIOUSNESS),
)


def _match(normalized: str, pattern: str) -> bool:
    # Patterns match on word starts so "faint" also catches "fainted", but "weakness"
    # inside an unrelated longer word does not.
    return f" {pattern}" in normalized


def detect(text: str) -> list[RedFlagRule]:
    normalized = normalize(text)
    checked = _SAFE_EXPRESSIONS.sub("|", normalized)
    combined = {rule_id for rule_id, first, second in _COMBINATIONS if first.search(checked) and second.search(checked)}
    return [rule for rule, patterns in _COMPILED if rule.id in combined or any(_match(normalized, p) for p in patterns)]
