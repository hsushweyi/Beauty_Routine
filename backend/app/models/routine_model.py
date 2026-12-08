"""
MongoDB (Beanie ODM) Document Model များ။
Routine၊ Product (PAO) နှင့် CompletionLog များကို သိမ်းဆည်းရန် အသုံးပြုသည်။
"""

from datetime import datetime, timezone
from enum import Enum
from typing import List, Optional

from beanie import Document, Indexed
from pydantic import BaseModel, Field


def utc_now() -> datetime:
    """လက်ရှိ UTC အချိန်ကို Timezone-aware အဖြစ် ပြန်ပေးသည်။"""
    return datetime.now(timezone.utc)


class ProductCategory(str, Enum):
    """အလှကုန်ပစ္စည်း အမျိုးအစားများ (FR-1.2)။"""

    CLEANSER = "Cleanser"
    TONER = "Toner"
    SERUM = "Serum"
    MOISTURIZER = "Moisturizer"
    SUNSCREEN = "Sunscreen"
    MASK = "Mask"
    OTHER = "Other"


class RoutineType(str, Enum):
    """Routine အမျိုးအစားများ (FR-1.1)။"""

    MORNING = "morning"
    NIGHT = "night"
    EXFOLIATION = "exfoliation"
    CUSTOM = "custom"


class ConflictSeverity(str, Enum):
    """Active Ingredient ဓာတ်မတည့်မှု အန္တရာယ်အဆင့် (FR-1.3)။"""

    WARNING = "warning"
    HIGH_RISK = "high_risk"


class ExpiryStatus(str, Enum):
    """ပစ္စည်း PAO သက်တမ်း အခြေအနေ (FR-4.2)။"""

    ACTIVE = "Active"
    EXPIRING_SOON = "Expiring Soon"
    EXPIRED = "Expired"


class RoutineStepEmbedded(BaseModel):
    """Routine တစ်ခုအတွင်းရှိ အဆင့်တစ်ခုချင်းစီ၏ Embedded Model (FR-1.2)။"""

    id: str
    order_index: int = Field(ge=0)
    product_name: str = Field(min_length=1, max_length=120)
    category: ProductCategory = ProductCategory.CLEANSER
    instructions: str = Field(default="", max_length=500)
    duration_seconds: int = Field(ge=10, le=1800, default=60)
    active_ingredients: List[str] = Field(default_factory=list)
    product_id: Optional[str] = None


class RoutineDocument(Document):
    """
    MongoDB 'routines' Collection အတွက် Beanie Document Model ဖြစ်သည်။
    Last-Write-Wins Sync (NFR-3.2) အတွက် updated_at နှင့် is_deleted ပါဝင်သည်။
    """

    client_id: Indexed(str)  # type: ignore[valid-type]
    user_id: Indexed(str) = "default_user"  # type: ignore[valid-type]
    name: str = Field(min_length=1, max_length=100)
    routine_type: RoutineType = RoutineType.MORNING
    steps: List[RoutineStepEmbedded] = Field(default_factory=list)
    auto_advance: bool = True
    reminder_time: Optional[str] = None  # "HH:MM" ပုံစံ
    is_template: bool = False
    schema_version: int = 1
    is_deleted: bool = False
    created_at: datetime = Field(default_factory=utc_now)
    updated_at: datetime = Field(default_factory=utc_now)

    class Settings:
        name = "routines"


class ProductDocument(Document):
    """
    MongoDB 'products' Collection အတွက် Beanie Document Model ဖြစ်သည်။ (FR-4.1, FR-4.2)
    """

    client_id: Indexed(str)  # type: ignore[valid-type]
    user_id: Indexed(str) = "default_user"  # type: ignore[valid-type]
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

    class Settings:
        name = "products"


class CompletionLogDocument(Document):
    """
    MongoDB 'completion_logs' Collection အတွက် Beanie Document Model ဖြစ်သည်။ (FR-3.1, FR-3.2, FR-3.3)
    """

    client_id: Indexed(str)  # type: ignore[valid-type]
    user_id: Indexed(str) = "default_user"  # type: ignore[valid-type]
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

    class Settings:
        name = "completion_logs"
