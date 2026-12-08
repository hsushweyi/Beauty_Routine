"""
Routine၊ Product (PAO)၊ Ingredient Conflict Rule Engine နှင့်
Last-Write-Wins Cloud Sync Logic များကို ကိုင်တွယ်သည့် Controller Module ဖြစ်သည်။
"""

from calendar import monthrange
from datetime import datetime, timedelta, timezone
from typing import Dict, List, Optional, Tuple

from app.config.database import DatabaseManager
from app.models.routine_model import (
    CompletionLogDocument,
    ConflictSeverity,
    ExpiryStatus,
    ProductCategory,
    ProductDocument,
    RoutineDocument,
    RoutineStepEmbedded,
    RoutineType,
    utc_now,
)
from app.schemas.routine_schema import (
    CompletionLogSchema,
    ConflictAlertSchema,
    ProductCreateSchema,
    ProductResponseSchema,
    RoutineCreateSchema,
    RoutineResponseSchema,
    RoutineStepSchema,
    StreakSummarySchema,
    SyncPayloadRequestSchema,
    SyncPayloadResponseSchema,
)


# Active Ingredient ဓာတ်မတည့်မှု Rule Matrix (FR-1.3)
# တစ်ချိန်တည်း အတူမသုံးသင့်သော ပါဝင်ပစ္စည်းအတွဲများနှင့် မြန်မာဘာသာ ရှင်းလင်းချက်များ
INGREDIENT_CONFLICT_RULES: List[Dict[str, object]] = [
    {
        "group_a": {"retinol", "retinoid", "tretinoin", "adapalene"},
        "group_b": {"aha", "bha", "glycolic acid", "salicylic acid", "lactic acid", "mandelic acid"},
        "severity": ConflictSeverity.HIGH_RISK,
        "title_my": "Retinol နှင့် AHA/BHA Acids တွဲဖက်မှု အန္တရာယ်ရှိနိုင်သည်",
        "explanation_my": (
            "Retinol နှင့် AHA/BHA (Exfoliating Acids) တို့ကို တစ်ချိန်တည်း အတူသုံးပါက "
            "အသားအရေ အလွန်အကျွံ ခြောက်သွေ့ခြင်း၊ နီမြန်းခြင်းနှင့် Skin Barrier ပျက်စီးခြင်း ဖြစ်နိုင်ပါသည်။"
        ),
        "recommendation_my": "တစ်ညခြားစီ ခွဲသုံးပါ သို့မဟုတ် Acids ကို မနက်ပိုင်း/အခြားနေ့တွင် သုံးပါ။",
    },
    {
        "group_a": {"vitamin c", "ascorbic acid", "l-ascorbic acid"},
        "group_b": {"benzoyl peroxide"},
        "severity": ConflictSeverity.HIGH_RISK,
        "title_my": "Vitamin C နှင့် Benzoyl Peroxide ဓာတ်ပြယ်စေနိုင်သည်",
        "explanation_my": (
            "Benzoyl Peroxide သည် Vitamin C ကို Oxidize ဖြစ်စေပြီး နှစ်မျိုးလုံး၏ အာနိသင်ကို "
            "လျော့ကျစေသည့်အပြင် အသားအရေ ယားယံနီမြန်းစေနိုင်ပါသည်။"
        ),
        "recommendation_my": "Vitamin C ကို မနက်ပိုင်းတွင် သုံးပြီး Benzoyl Peroxide ကို ညပိုင်းတွင် ခွဲသုံးပါ။",
    },
    {
        "group_a": {"retinol", "retinoid", "tretinoin", "adapalene"},
        "group_b": {"benzoyl peroxide"},
        "severity": ConflictSeverity.HIGH_RISK,
        "title_my": "Retinol နှင့် Benzoyl Peroxide တွဲသုံးရန် မသင့်ပါ",
        "explanation_my": (
            "Benzoyl Peroxide သည် Retinol ၏ အာနိသင်ကို ပျက်ပြယ်စေနိုင်ပြီး "
            "အရေပြား အလွန်အမင်း လောင်ကျွမ်းခြောက်သွေ့မှုကို ဖြစ်စေနိုင်ပါသည်။"
        ),
        "recommendation_my": "Benzoyl Peroxide ကို မနက်ပိုင်း Cleanser အဖြစ်သာ သုံးပြီး Retinol ကို ညပိုင်းတွင် သုံးပါ။",
    },
    {
        "group_a": {"retinol", "retinoid", "tretinoin"},
        "group_b": {"vitamin c", "ascorbic acid", "l-ascorbic acid"},
        "severity": ConflictSeverity.WARNING,
        "title_my": "Retinol နှင့် Vitamin C တစ်ပြိုင်နက်သုံးပါက ယားယံနိုင်သည်",
        "explanation_my": (
            "pH အဆင့် မတူညီသောကြောင့် တစ်ချိန်တည်း အတူလိမ်းပါက Sensitive Skin များတွင် "
            "စပ်ဖျဉ်းဖျဉ်း ဖြစ်ခြင်းနှင့် ယားယံခြင်း ဖြစ်နိုင်ပါသည်။"
        ),
        "recommendation_my": "Vitamin C ကို မနက်ပိုင်း (Sunscreen နှင့်တွဲ)၊ Retinol ကို ညပိုင်းတွင် သုံးပါ။",
    },
    {
        "group_a": {"vitamin c", "ascorbic acid", "l-ascorbic acid"},
        "group_b": {"aha", "bha", "glycolic acid", "salicylic acid", "lactic acid"},
        "severity": ConflictSeverity.WARNING,
        "title_my": "Vitamin C နှင့် AHA/BHA Acids pH မညီမျှမှု ဖြစ်နိုင်သည်",
        "explanation_my": (
            "Acids နှင့် Vitamin C နှစ်မျိုးလုံးသည် pH နိမ့်သော Active များဖြစ်၍ "
            "တစ်ချိန်တည်းသုံးပါက အသားအရေ စပ်ခြင်းနှင့် Barrier အားနည်းခြင်း ဖြစ်နိုင်ပါသည်။"
        ),
        "recommendation_my": "မနက်ပိုင်းနှင့် ညပိုင်း ခွဲ၍ အသုံးပြုရန် အကြံပြုပါသည်။",
    },
    {
        "group_a": {"copper peptides", "peptides"},
        "group_b": {"aha", "bha", "glycolic acid", "salicylic acid", "vitamin c", "ascorbic acid"},
        "severity": ConflictSeverity.WARNING,
        "title_my": "Copper Peptides နှင့် Acids / Vitamin C တွဲဖက်မှု သတိပြုရန်",
        "explanation_my": (
            "pH နိမ့်သော Acids သို့မဟုတ် Vitamin C သည် Peptides ၏ ဖွဲ့စည်းပုံကို အားနည်းစေနိုင်ပါသည်။"
        ),
        "recommendation_my": "Peptides ကို အခြား Routine အချိန်တွင် သီးခြားအသုံးပြုပါ။",
    },
]


def _ensure_utc(dt: Optional[datetime]) -> Optional[datetime]:
    """Datetime ကို Timezone-aware UTC အဖြစ် ပြောင်းလဲပေးသည်။"""
    if dt is None:
        return None
    if dt.tzinfo is None:
        return dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def _add_months(dt: datetime, months: int) -> datetime:
    """ရက်စွဲတစ်ခုပေါ်သို့ PAO လအရေအတွက် ပေါင်းထည့်တွက်ချက်သည်။"""
    month_index = dt.month - 1 + months
    year = dt.year + month_index // 12
    month = month_index % 12 + 1
    max_day = monthrange(year, month)[1]
    day = min(dt.day, max_day)
    return dt.replace(year=year, month=month, day=day)


def _normalize_ingredients(ingredients: List[str]) -> List[str]:
    """ပါဝင်ပစ္စည်းအမည်များကို စာလုံးသေးနှင့် Space ရှင်းလင်းပေးသည်။"""
    return [item.strip().lower() for item in ingredients if item and item.strip()]


class RoutineController:
    """
    Business Logic၊ Rule Engine၊ PAO Calculator နှင့်
    In-Memory / MongoDB Dual Storage Sync Handler ဖြစ်သည်။
    """

    # MongoDB မချိတ်ဆက်ရသေးသည့် အခြေအနေ (သို့မဟုတ် Unit Test) အတွက် Memory Store
    _mem_routines: Dict[str, RoutineCreateSchema] = {}
    _mem_products: Dict[str, ProductCreateSchema] = {}
    _mem_logs: Dict[str, CompletionLogSchema] = {}

    @classmethod
    def reset_memory_store(cls) -> None:
        """Unit Test များအတွက် Memory Store ကို ရှင်းလင်းပေးသည်။"""
        cls._mem_routines.clear()
        cls._mem_products.clear()
        cls._mem_logs.clear()

    @staticmethod
    def check_ingredient_conflicts(
        steps: List[RoutineStepSchema],
    ) -> List[ConflictAlertSchema]:
        """
        FR-1.3: Routine အဆင့်များအတွင်းရှိ Active Ingredients များကို
        Conflict Matrix ဖြင့် တိုက်ဆိုင်စစ်ဆေးပြီး သတိပေးချက်စာရင်း ထုတ်ပေးသည်။
        """
        alerts: List[ConflictAlertSchema] = []
        seen_pairs = set()

        for i in range(len(steps)):
            ing_i = _normalize_ingredients(steps[i].active_ingredients)
            if not ing_i:
                continue
            for j in range(i + 1, len(steps)):
                ing_j = _normalize_ingredients(steps[j].active_ingredients)
                if not ing_j:
                    continue

                for rule in INGREDIENT_CONFLICT_RULES:
                    group_a = rule["group_a"]
                    group_b = rule["group_b"]
                    match_ab = any(a in group_a for a in ing_i) and any(
                        b in group_b for b in ing_j
                    )
                    match_ba = any(b in group_b for b in ing_i) and any(
                        a in group_a for a in ing_j
                    )
                    if not (match_ab or match_ba):
                        continue

                    pair_key = (
                        min(steps[i].id, steps[j].id),
                        max(steps[i].id, steps[j].id),
                        str(rule["title_my"]),
                    )
                    if pair_key in seen_pairs:
                        continue
                    seen_pairs.add(pair_key)

                    matched_a = next(
                        (x for x in steps[i].active_ingredients if x.strip().lower() in (group_a | group_b)),
                        steps[i].active_ingredients[0],
                    )
                    matched_b = next(
                        (x for x in steps[j].active_ingredients if x.strip().lower() in (group_a | group_b)),
                        steps[j].active_ingredients[0],
                    )
                    alerts.append(
                        ConflictAlertSchema(
                            ingredient_a=matched_a,
                            ingredient_b=matched_b,
                            step_a_name=steps[i].product_name,
                            step_b_name=steps[j].product_name,
                            severity=rule["severity"],  # type: ignore[arg-type]
                            title_my=str(rule["title_my"]),
                            explanation_my=str(rule["explanation_my"]),
                            recommendation_my=str(rule["recommendation_my"]),
                        )
                    )
        return alerts

    @staticmethod
    def compute_product_expiry(
        product: ProductCreateSchema,
        reference_time: Optional[datetime] = None,
    ) -> ProductResponseSchema:
        """
        FR-4.1 & FR-4.2: opened_date + PAO_months မှ သက်တမ်းကုန်ဆုံးရက်ကို တွက်ချက်ပြီး
        Active / Expiring Soon (၁၄ ရက်အလို) / Expired အဖြစ် သတ်မှတ်ပေးသည်။
        """
        now = _ensure_utc(reference_time) or utc_now()
        opened = _ensure_utc(product.opened_date)

        expiry_date: Optional[datetime] = None
        days_remaining: Optional[int] = None
        status = ExpiryStatus.ACTIVE

        if opened is not None:
            expiry_date = _add_months(opened, product.pao_months)
            delta = expiry_date.date() - now.date()
            days_remaining = delta.days
            if days_remaining <= 0:
                status = ExpiryStatus.EXPIRED
            elif days_remaining <= 14:
                status = ExpiryStatus.EXPIRING_SOON
            else:
                status = ExpiryStatus.ACTIVE

        return ProductResponseSchema(
            **product.model_dump(),
            expiry_date=expiry_date,
            days_remaining=days_remaining,
            expiry_status=status,
        )

    @staticmethod
    def calculate_streaks(
        logs: List[CompletionLogSchema],
        reference_date: Optional[datetime] = None,
    ) -> StreakSummarySchema:
        """
        FR-3.2: ပြီးမြောက်မှု မှတ်တမ်းများမှ လက်ရှိ Streak နှင့် အရှည်ဆုံး Streak ကို တွက်ချက်သည်။
        """
        active_logs = [log for log in logs if not log.is_deleted]
        if not active_logs:
            return StreakSummarySchema(current_streak=0, longest_streak=0, total_completions=0)

        unique_dates = sorted(
            {(_ensure_utc(log.completed_at) or utc_now()).date() for log in active_logs}
        )
        today = (_ensure_utc(reference_date) or utc_now()).date()

        # Longest streak တွက်ချက်ခြင်း
        longest = 1
        running = 1
        for idx in range(1, len(unique_dates)):
            if (unique_dates[idx] - unique_dates[idx - 1]).days == 1:
                running += 1
                longest = max(longest, running)
            else:
                running = 1

        # Current streak တွက်ချက်ခြင်း (ယနေ့ သို့မဟုတ် မနေ့က ပြီးမြောက်ထားမှ ဆက်တိုက်အဖြစ် ရေတွက်သည်)
        current = 0
        latest = unique_dates[-1]
        if latest in (today, today - timedelta(days=1)):
            current = 1
            cursor = latest - timedelta(days=1)
            date_set = set(unique_dates)
            while cursor in date_set:
                current += 1
                cursor -= timedelta(days=1)

        return StreakSummarySchema(
            current_streak=current,
            longest_streak=longest,
            total_completions=len(active_logs),
        )

    @staticmethod
    def get_starter_templates(user_id: str = "default_user") -> List[RoutineResponseSchema]:
        """
        FR-1.4: စတင်အသုံးပြုသူများအတွက် Basic Morning နှင့် Night Routine Template များ ပြန်ပေးသည်။
        """
        now = utc_now()
        morning = RoutineCreateSchema(
            client_id="template_morning_basic",
            user_id=user_id,
            name="မနက်ပိုင်း အခြေခံ Routine (Basic Morning)",
            routine_type=RoutineType.MORNING,
            auto_advance=True,
            reminder_time="07:30",
            is_template=True,
            created_at=now,
            updated_at=now,
            steps=[
                RoutineStepSchema(
                    id="tm_1",
                    order_index=0,
                    product_name="Gentle Hydrating Cleanser",
                    category=ProductCategory.CLEANSER,
                    instructions="မျက်နှာကို ရေအေးဖြင့် စိုစွတ်စေပြီး စက္ကန့် ၆၀ ကြာ ညင်သာစွာ ဆေးကြောပါ။",
                    duration_seconds=60,
                    active_ingredients=["Glycerin"],
                ),
                RoutineStepSchema(
                    id="tm_2",
                    order_index=1,
                    product_name="Soothing Hydrating Toner",
                    category=ProductCategory.TONER,
                    instructions="လက်ဖဝါးဖြင့် မျက်နှာပေါ် ညင်သာစွာ ပုတ်လိမ်းပြီး စုပ်ယူပါစေ။",
                    duration_seconds=30,
                    active_ingredients=["Hyaluronic Acid"],
                ),
                RoutineStepSchema(
                    id="tm_3",
                    order_index=2,
                    product_name="Barrier Repair Moisturizer",
                    category=ProductCategory.MOISTURIZER,
                    instructions="မျက်နှာနှင့် လည်ပင်းတစ်ဝိုက် အစိုဓာတ်ထိန်းရန် ညီညာစွာ လိမ်းပါ။",
                    duration_seconds=45,
                    active_ingredients=["Ceramides", "Panthenol"],
                ),
                RoutineStepSchema(
                    id="tm_4",
                    order_index=3,
                    product_name="Broad Spectrum Sunscreen SPF 50+",
                    category=ProductCategory.SUNSCREEN,
                    instructions="နေရောင်ကာခရင်မ် လက်ချောင်း ၂ ချောင်းစာ လိမ်းပြီး စုပ်ယူချိန် ၁ မိနစ် စောင့်ပါ။",
                    duration_seconds=60,
                    active_ingredients=["UV Filters"],
                ),
            ],
        )
        night = RoutineCreateSchema(
            client_id="template_night_basic",
            user_id=user_id,
            name="ညပိုင်း အခြေခံ Routine (Basic Night)",
            routine_type=RoutineType.NIGHT,
            auto_advance=True,
            reminder_time="21:30",
            is_template=True,
            created_at=now,
            updated_at=now,
            steps=[
                RoutineStepSchema(
                    id="tn_1",
                    order_index=0,
                    product_name="Deep Cleansing Oil / Foam",
                    category=ProductCategory.CLEANSER,
                    instructions="တစ်နေ့တာ မိတ်ကပ်နှင့် နေရောင်ကာခရင်မ်များကို ၁ မိနစ်ကြာ သေချာဆေးကြောပါ။",
                    duration_seconds=60,
                    active_ingredients=["Centella"],
                ),
                RoutineStepSchema(
                    id="tn_2",
                    order_index=1,
                    product_name="Niacinamide Calming Serum",
                    category=ProductCategory.SERUM,
                    instructions="၂-၃ စက်ခန့် မျက်နှာအနှံ့ ညင်သာစွာ ပုတ်လိမ်းပြီး စုပ်ယူပါစေ။",
                    duration_seconds=60,
                    active_ingredients=["Niacinamide"],
                ),
                RoutineStepSchema(
                    id="tn_3",
                    order_index=2,
                    product_name="Rich Night Cream",
                    category=ProductCategory.MOISTURIZER,
                    instructions="ညအိပ်နေစဉ် အသားအရေ ပြန်လည်ပြုပြင်ရန် ခပ်ထူထူ လိမ်းအိပ်ပါ။",
                    duration_seconds=60,
                    active_ingredients=["Ceramides", "Squalane"],
                ),
            ],
        )
        return [
            RoutineResponseSchema(
                **morning.model_dump(),
                conflict_alerts=RoutineController.check_ingredient_conflicts(morning.steps),
            ),
            RoutineResponseSchema(
                **night.model_dump(),
                conflict_alerts=RoutineController.check_ingredient_conflicts(night.steps),
            ),
        ]

    @classmethod
    async def upsert_routine(cls, payload: RoutineCreateSchema) -> RoutineResponseSchema:
        """
        Routine ကို Last-Write-Wins (LWW) စည်းမျဉ်းဖြင့် သိမ်းဆည်း/ပြင်ဆင်သည်။
        """
        incoming_updated = _ensure_utc(payload.updated_at) or utc_now()
        payload.updated_at = incoming_updated
        payload.created_at = _ensure_utc(payload.created_at) or incoming_updated

        if DatabaseManager.is_connected:
            existing = await RoutineDocument.find_one(
                RoutineDocument.user_id == payload.user_id,
                RoutineDocument.client_id == payload.client_id,
            )
            if existing is None:
                doc = RoutineDocument(
                    client_id=payload.client_id,
                    user_id=payload.user_id,
                    name=payload.name,
                    routine_type=payload.routine_type,
                    steps=[RoutineStepEmbedded(**s.model_dump()) for s in payload.steps],
                    auto_advance=payload.auto_advance,
                    reminder_time=payload.reminder_time,
                    is_template=payload.is_template,
                    schema_version=payload.schema_version,
                    is_deleted=payload.is_deleted,
                    created_at=payload.created_at,
                    updated_at=payload.updated_at,
                )
                await doc.insert()
                chosen = payload
            else:
                existing_updated = _ensure_utc(existing.updated_at) or utc_now()
                if incoming_updated >= existing_updated:
                    existing.name = payload.name
                    existing.routine_type = payload.routine_type
                    existing.steps = [RoutineStepEmbedded(**s.model_dump()) for s in payload.steps]
                    existing.auto_advance = payload.auto_advance
                    existing.reminder_time = payload.reminder_time
                    existing.is_template = payload.is_template
                    existing.schema_version = payload.schema_version
                    existing.is_deleted = payload.is_deleted
                    existing.updated_at = incoming_updated
                    await existing.save()
                    chosen = payload
                else:
                    chosen = RoutineCreateSchema(
                        client_id=existing.client_id,
                        user_id=existing.user_id,
                        name=existing.name,
                        routine_type=existing.routine_type,
                        steps=[RoutineStepSchema(**s.model_dump()) for s in existing.steps],
                        auto_advance=existing.auto_advance,
                        reminder_time=existing.reminder_time,
                        is_template=existing.is_template,
                        schema_version=existing.schema_version,
                        is_deleted=existing.is_deleted,
                        created_at=_ensure_utc(existing.created_at) or utc_now(),
                        updated_at=existing_updated,
                    )
        else:
            key = f"{payload.user_id}:{payload.client_id}"
            existing_mem = cls._mem_routines.get(key)
            if existing_mem is None or incoming_updated >= (_ensure_utc(existing_mem.updated_at) or utc_now()):
                cls._mem_routines[key] = payload
                chosen = payload
            else:
                chosen = existing_mem

        return RoutineResponseSchema(
            **chosen.model_dump(),
            conflict_alerts=cls.check_ingredient_conflicts(chosen.steps),
        )

    @classmethod
    async def list_routines(
        cls,
        user_id: str = "default_user",
        include_deleted: bool = False,
    ) -> List[RoutineResponseSchema]:
        """သတ်မှတ်ထားသော User ၏ Routine စာရင်းကို ပြန်ပေးသည်။"""
        items: List[RoutineCreateSchema] = []
        if DatabaseManager.is_connected:
            query = RoutineDocument.find(RoutineDocument.user_id == user_id)
            docs = await query.to_list()
            for doc in docs:
                if not include_deleted and doc.is_deleted:
                    continue
                items.append(
                    RoutineCreateSchema(
                        client_id=doc.client_id,
                        user_id=doc.user_id,
                        name=doc.name,
                        routine_type=doc.routine_type,
                        steps=[RoutineStepSchema(**s.model_dump()) for s in doc.steps],
                        auto_advance=doc.auto_advance,
                        reminder_time=doc.reminder_time,
                        is_template=doc.is_template,
                        schema_version=doc.schema_version,
                        is_deleted=doc.is_deleted,
                        created_at=_ensure_utc(doc.created_at) or utc_now(),
                        updated_at=_ensure_utc(doc.updated_at) or utc_now(),
                    )
                )
        else:
            for item in cls._mem_routines.values():
                if item.user_id != user_id:
                    continue
                if not include_deleted and item.is_deleted:
                    continue
                items.append(item)

        return [
            RoutineResponseSchema(
                **r.model_dump(),
                conflict_alerts=cls.check_ingredient_conflicts(r.steps),
            )
            for r in items
        ]

    @classmethod
    async def delete_routine(cls, client_id: str, user_id: str = "default_user") -> bool:
        """Routine ကို Soft-Delete (Tombstone) ပြုလုပ်ပြီး Sync အတွက် မှတ်တမ်းတင်သည်။"""
        now = utc_now()
        if DatabaseManager.is_connected:
            doc = await RoutineDocument.find_one(
                RoutineDocument.user_id == user_id,
                RoutineDocument.client_id == client_id,
            )
            if doc is None:
                return False
            doc.is_deleted = True
            doc.updated_at = now
            await doc.save()
            return True

        key = f"{user_id}:{client_id}"
        existing = cls._mem_routines.get(key)
        if existing is None:
            return False
        existing.is_deleted = True
        existing.updated_at = now
        return True

    @classmethod
    async def upsert_product(cls, payload: ProductCreateSchema) -> ProductResponseSchema:
        """Product ကို Last-Write-Wins (LWW) စည်းမျဉ်းဖြင့် သိမ်းဆည်း/ပြင်ဆင်သည်။"""
        incoming_updated = _ensure_utc(payload.updated_at) or utc_now()
        payload.updated_at = incoming_updated
        payload.created_at = _ensure_utc(payload.created_at) or incoming_updated
        payload.opened_date = _ensure_utc(payload.opened_date)

        if DatabaseManager.is_connected:
            existing = await ProductDocument.find_one(
                ProductDocument.user_id == payload.user_id,
                ProductDocument.client_id == payload.client_id,
            )
            if existing is None:
                doc = ProductDocument(**payload.model_dump())
                await doc.insert()
                chosen = payload
            else:
                existing_updated = _ensure_utc(existing.updated_at) or utc_now()
                if incoming_updated >= existing_updated:
                    for field, val in payload.model_dump().items():
                        setattr(existing, field, val)
                    await existing.save()
                    chosen = payload
                else:
                    chosen = ProductCreateSchema(
                        client_id=existing.client_id,
                        user_id=existing.user_id,
                        brand=existing.brand,
                        name=existing.name,
                        category=existing.category,
                        active_ingredients=existing.active_ingredients,
                        opened_date=_ensure_utc(existing.opened_date),
                        pao_months=existing.pao_months,
                        notes=existing.notes,
                        schema_version=existing.schema_version,
                        is_deleted=existing.is_deleted,
                        created_at=_ensure_utc(existing.created_at) or utc_now(),
                        updated_at=existing_updated,
                    )
        else:
            key = f"{payload.user_id}:{payload.client_id}"
            existing_mem = cls._mem_products.get(key)
            if existing_mem is None or incoming_updated >= (_ensure_utc(existing_mem.updated_at) or utc_now()):
                cls._mem_products[key] = payload
                chosen = payload
            else:
                chosen = existing_mem

        return cls.compute_product_expiry(chosen)

    @classmethod
    async def list_products(
        cls,
        user_id: str = "default_user",
        include_deleted: bool = False,
    ) -> List[ProductResponseSchema]:
        """Product စာရင်းနှင့် PAO သက်တမ်းအခြေအနေများကို ပြန်ပေးသည်။"""
        items: List[ProductCreateSchema] = []
        if DatabaseManager.is_connected:
            docs = await ProductDocument.find(ProductDocument.user_id == user_id).to_list()
            for doc in docs:
                if not include_deleted and doc.is_deleted:
                    continue
                items.append(
                    ProductCreateSchema(
                        client_id=doc.client_id,
                        user_id=doc.user_id,
                        brand=doc.brand,
                        name=doc.name,
                        category=doc.category,
                        active_ingredients=doc.active_ingredients,
                        opened_date=_ensure_utc(doc.opened_date),
                        pao_months=doc.pao_months,
                        notes=doc.notes,
                        schema_version=doc.schema_version,
                        is_deleted=doc.is_deleted,
                        created_at=_ensure_utc(doc.created_at) or utc_now(),
                        updated_at=_ensure_utc(doc.updated_at) or utc_now(),
                    )
                )
        else:
            for item in cls._mem_products.values():
                if item.user_id != user_id:
                    continue
                if not include_deleted and item.is_deleted:
                    continue
                items.append(item)

        return [cls.compute_product_expiry(p) for p in items]

    @classmethod
    async def delete_product(cls, client_id: str, user_id: str = "default_user") -> bool:
        """Product ကို Soft-Delete ပြုလုပ်သည်။"""
        now = utc_now()
        if DatabaseManager.is_connected:
            doc = await ProductDocument.find_one(
                ProductDocument.user_id == user_id,
                ProductDocument.client_id == client_id,
            )
            if doc is None:
                return False
            doc.is_deleted = True
            doc.updated_at = now
            await doc.save()
            return True

        key = f"{user_id}:{client_id}"
        existing = cls._mem_products.get(key)
        if existing is None:
            return False
        existing.is_deleted = True
        existing.updated_at = now
        return True

    @classmethod
    async def upsert_log(cls, payload: CompletionLogSchema) -> CompletionLogSchema:
        """Routine ပြီးမြောက်မှု မှတ်တမ်းကို LWW စည်းမျဉ်းဖြင့် သိမ်းဆည်းသည်။"""
        incoming_updated = _ensure_utc(payload.updated_at) or utc_now()
        payload.updated_at = incoming_updated
        payload.completed_at = _ensure_utc(payload.completed_at) or incoming_updated

        if DatabaseManager.is_connected:
            existing = await CompletionLogDocument.find_one(
                CompletionLogDocument.user_id == payload.user_id,
                CompletionLogDocument.client_id == payload.client_id,
            )
            if existing is None:
                doc = CompletionLogDocument(**payload.model_dump())
                await doc.insert()
                return payload
            existing_updated = _ensure_utc(existing.updated_at) or utc_now()
            if incoming_updated >= existing_updated:
                for field, val in payload.model_dump().items():
                    setattr(existing, field, val)
                await existing.save()
                return payload
            return CompletionLogSchema(
                client_id=existing.client_id,
                user_id=existing.user_id,
                routine_id=existing.routine_id,
                routine_name=existing.routine_name,
                completed_at=_ensure_utc(existing.completed_at) or utc_now(),
                total_duration_seconds=existing.total_duration_seconds,
                products_used=existing.products_used,
                skin_condition_emoji=existing.skin_condition_emoji,
                notes=existing.notes,
                photo_relative_path=existing.photo_relative_path,
                schema_version=existing.schema_version,
                is_deleted=existing.is_deleted,
                updated_at=existing_updated,
            )

        key = f"{payload.user_id}:{payload.client_id}"
        existing_mem = cls._mem_logs.get(key)
        if existing_mem is None or incoming_updated >= (_ensure_utc(existing_mem.updated_at) or utc_now()):
            cls._mem_logs[key] = payload
            return payload
        return existing_mem

    @classmethod
    async def list_logs(
        cls,
        user_id: str = "default_user",
        include_deleted: bool = False,
    ) -> List[CompletionLogSchema]:
        """Completion Log စာရင်းကို ရက်စွဲအလိုက် (နောက်ဆုံးမှ အစဉ်လိုက်) ပြန်ပေးသည်။"""
        items: List[CompletionLogSchema] = []
        if DatabaseManager.is_connected:
            docs = await CompletionLogDocument.find(
                CompletionLogDocument.user_id == user_id
            ).to_list()
            for doc in docs:
                if not include_deleted and doc.is_deleted:
                    continue
                items.append(
                    CompletionLogSchema(
                        client_id=doc.client_id,
                        user_id=doc.user_id,
                        routine_id=doc.routine_id,
                        routine_name=doc.routine_name,
                        completed_at=_ensure_utc(doc.completed_at) or utc_now(),
                        total_duration_seconds=doc.total_duration_seconds,
                        products_used=doc.products_used,
                        skin_condition_emoji=doc.skin_condition_emoji,
                        notes=doc.notes,
                        photo_relative_path=doc.photo_relative_path,
                        schema_version=doc.schema_version,
                        is_deleted=doc.is_deleted,
                        updated_at=_ensure_utc(doc.updated_at) or utc_now(),
                    )
                )
        else:
            for item in cls._mem_logs.values():
                if item.user_id != user_id:
                    continue
                if not include_deleted and item.is_deleted:
                    continue
                items.append(item)

        items.sort(key=lambda x: x.completed_at, reverse=True)
        return items

    @classmethod
    async def sync_all(cls, payload: SyncPayloadRequestSchema) -> SyncPayloadResponseSchema:
        """
        NFR-3.2: Bi-directional Last-Write-Wins (LWW) Cloud Sync Handler ဖြစ်သည်။
        Client မှ ပေးပို့သော Routine/Product/Log များကို updated_at နှိုင်းယှဉ်ပေါင်းစည်းပြီး
        နောက်ဆုံး Server State ကို ပြန်လည်ပေးပို့သည်။
        """
        for routine in payload.routines:
            routine.user_id = payload.user_id
            await cls.upsert_routine(routine)

        for product in payload.products:
            product.user_id = payload.user_id
            await cls.upsert_product(product)

        for log in payload.logs:
            log.user_id = payload.user_id
            await cls.upsert_log(log)

        all_routines = await cls.list_routines(user_id=payload.user_id, include_deleted=True)
        all_products = await cls.list_products(user_id=payload.user_id, include_deleted=True)
        all_logs = await cls.list_logs(user_id=payload.user_id, include_deleted=True)

        since = _ensure_utc(payload.last_synced_at)
        if since is not None:
            all_routines = [r for r in all_routines if (_ensure_utc(r.updated_at) or utc_now()) >= since]
            all_products = [p for p in all_products if (_ensure_utc(p.updated_at) or utc_now()) >= since]
            all_logs = [l for l in all_logs if (_ensure_utc(l.updated_at) or utc_now()) >= since]

        full_logs = await cls.list_logs(user_id=payload.user_id, include_deleted=False)
        streak_summary = cls.calculate_streaks(full_logs)

        return SyncPayloadResponseSchema(
            synced_at=utc_now(),
            routines=all_routines,
            products=all_products,
            logs=all_logs,
            streak_summary=streak_summary,
        )
