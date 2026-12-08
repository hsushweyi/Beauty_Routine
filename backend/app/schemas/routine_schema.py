"""
API Request/Response နှင့် Cloud Sync အတွက် Pydantic v2 Schema များ။
"""

from datetime import datetime
from typing import List, Optional

from pydantic import BaseModel, Field

from app.models.routine_model import (
    ConflictSeverity,
    ExpiryStatus,
    ProductCategory,
    RoutineType,
    utc_now,
)


class RoutineStepSchema(BaseModel):
    """Routine အဆင့်တစ်ခုချင်းစီ Schema (FR-1.2: ၁၀ စက္ကန့်မှ မိနစ် ၃၀ အထိ)။"""

    id: str
    order_index: int = Field(ge=0)
    product_name: str = Field(min_length=1, max_length=120)
    category: ProductCategory = ProductCategory.CLEANSER
    instructions: str = Field(default="", max_length=500)
    duration_seconds: int = Field(ge=10, le=1800, default=60)
    active_ingredients: List[str] = Field(default_factory=list)
    product_id: Optional[str] = None


class RoutineCreateSchema(BaseModel):
    """Routine အသစ်ဖန်တီးရန် Request Schema (FR-1.1)။"""

    client_id: str
    user_id: str = "default_user"
    name: str = Field(min_length=1, max_length=100)
    routine_type: RoutineType = RoutineType.MORNING
    steps: List[RoutineStepSchema] = Field(default_factory=list)
    auto_advance: bool = True
    reminder_time: Optional[str] = Field(default=None, pattern=r"^([01]\d|2[0-3]):[0-5]\d$")
    is_template: bool = False
    schema_version: int = 1
    is_deleted: bool = False
    created_at: datetime = Field(default_factory=utc_now)
    updated_at: datetime = Field(default_factory=utc_now)


class RoutineResponseSchema(RoutineCreateSchema):
    """Routine ပြန်ပေးသည့် Response Schema။"""

    conflict_alerts: List["ConflictAlertSchema"] = Field(default_factory=list)


class ConflictCheckRequestSchema(BaseModel):
    """Active Ingredients ဓာတ်မတည့်မှု စစ်ဆေးရန် Request Schema (FR-1.3)။"""

    steps: List[RoutineStepSchema] = Field(default_factory=list)


class ConflictAlertSchema(BaseModel):
    """Active Ingredients ဓာတ်မတည့်မှု သတိပေးချက် Schema (FR-1.3)။"""

    ingredient_a: str
    ingredient_b: str
    step_a_name: str
    step_b_name: str
    severity: ConflictSeverity
    title_my: str
    explanation_my: str
    recommendation_my: str


class ProductCreateSchema(BaseModel):
    """Product Shelf ပစ္စည်းအသစ် ထည့်သွင်း/ပြင်ဆင်ရန် Schema (FR-4.1)။"""

    client_id: str
    user_id: str = "default_user"
    brand: str = Field(min_length=1, max_length=100)
    name: str = Field(min_length=1, max_length=120)
    category: ProductCategory = ProductCategory.SERUM
    active_ingredients: List[str] = Field(default_factory=list)
    opened_date: Optional[datetime] = None
    pao_months: int = Field(ge=1, le=60, default=12)
    notes: Optional[str] = Field(default=None, max_length=500)
    schema_version: int = 1
    is_deleted: bool = False
    created_at: datetime = Field(default_factory=utc_now)
    updated_at: datetime = Field(default_factory=utc_now)


class ProductResponseSchema(ProductCreateSchema):
    """PAO သက်တမ်းတွက်ချက်ချက်ပါဝင်သော Product Response Schema (FR-4.2)။"""

    expiry_date: Optional[datetime] = None
    days_remaining: Optional[int] = None
    expiry_status: ExpiryStatus = ExpiryStatus.ACTIVE


class CompletionLogSchema(BaseModel):
    """Routine ပြီးမြောက်မှု မှတ်တမ်း Schema (FR-3.1, FR-3.2, FR-3.3)။"""

    client_id: str
    user_id: str = "default_user"
    routine_id: str
    routine_name: str
    completed_at: datetime = Field(default_factory=utc_now)
    total_duration_seconds: int = Field(ge=0, default=0)
    products_used: List[str] = Field(default_factory=list)
    skin_condition_emoji: str = "😊"
    notes: Optional[str] = Field(default=None, max_length=1000)
    photo_relative_path: Optional[str] = None
    schema_version: int = 1
    is_deleted: bool = False
    updated_at: datetime = Field(default_factory=utc_now)


class StreakSummarySchema(BaseModel):
    """Streak နှင့် စာရင်းအင်း အကျဉ်းချုပ် Schema (FR-3.2)။"""

    current_streak: int = 0
    longest_streak: int = 0
    total_completions: int = 0


class SyncPayloadRequestSchema(BaseModel):
    """
    Offline-First Client မှ Server သို့ Last-Write-Wins Sync ပေးပို့သည့် Schema (NFR-3.2)။
    """

    user_id: str = "default_user"
    last_synced_at: Optional[datetime] = None
    routines: List[RoutineCreateSchema] = Field(default_factory=list)
    products: List[ProductCreateSchema] = Field(default_factory=list)
    logs: List[CompletionLogSchema] = Field(default_factory=list)


class SyncPayloadResponseSchema(BaseModel):
    """
    Server မှ Client သို့ ပြန်လည်ပေးပို့သော ပေါင်းစည်းပြီး Sync ရလဒ် Schema (NFR-3.2)။
    """

    synced_at: datetime
    routines: List[RoutineResponseSchema] = Field(default_factory=list)
    products: List[ProductResponseSchema] = Field(default_factory=list)
    logs: List[CompletionLogSchema] = Field(default_factory=list)
    streak_summary: StreakSummarySchema
