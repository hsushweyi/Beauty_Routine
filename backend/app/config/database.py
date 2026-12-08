"""
MongoDB (Motor + Beanie) ချိတ်ဆက်မှုနှင့် ပတ်ဝန်းကျင်ဆိုင်ရာ ဆက်တင်များကို စီမံခန့်ခွဲသည့် Module ဖြစ်သည်။
"""

from functools import lru_cache
from typing import Optional

from beanie import init_beanie
from motor.motor_asyncio import AsyncIOMotorClient
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    """
    .env ဖိုင်မှ ဆက်တင်တန်ဖိုးများကို ဖတ်ယူသိမ်းဆည်းသည့် Class ဖြစ်သည်။
    """

    app_name: str = "Skincare Routine Timer & Logger API"
    app_version: str = "1.2.0"
    mongodb_uri: str = "mongodb://localhost:27017"
    mongodb_db_name: str = "skincare_routine_db"
    tls_enabled: bool = False
    ssl_certfile: Optional[str] = None
    ssl_keyfile: Optional[str] = None
    cors_origins: str = "*"

    model_config = SettingsConfigDict(
        env_file=".env",
        env_file_encoding="utf-8",
        extra="ignore",
    )


@lru_cache()
def get_settings() -> Settings:
    """ဆက်တင် Object ကို Singleton ပုံစံဖြင့် ပြန်ပေးသည်။"""
    return Settings()


class DatabaseManager:
    """
    Motor Client နှင့် Beanie ODM ချိတ်ဆက်မှုကို ထိန်းသိမ်းပေးသည့် Manager Class ဖြစ်သည်။
    """

    client: Optional[AsyncIOMotorClient] = None
    is_connected: bool = False

    @classmethod
    async def connect(cls) -> bool:
        """
        MongoDB သို့ ချိတ်ဆက်ပြီး Beanie Document Model များကို စတင်သတ်မှတ်သည်။
        ချိတ်ဆက်မှု အောင်မြင်ပါက True ပြန်ပေးသည်။
        """
        from app.models.routine_model import (
            CompletionLogDocument,
            ProductDocument,
            RoutineDocument,
        )

        settings = get_settings()
        try:
            cls.client = AsyncIOMotorClient(
                settings.mongodb_uri,
                serverSelectionTimeoutMS=3000,
                tls=settings.tls_enabled,
            )
            # ချိတ်ဆက်မှု တကယ်ရ/မရ Ping စစ်ဆေးခြင်း
            await cls.client.admin.command("ping")
            await init_beanie(
                database=cls.client[settings.mongodb_db_name],
                document_models=[
                    RoutineDocument,
                    ProductDocument,
                    CompletionLogDocument,
                ],
            )
            cls.is_connected = True
            return True
        except Exception:
            # MongoDB Server မဖွင့်ထားသေးသည့် အခြေအနေတွင် App မပြိုကွဲစေရန် ကိုင်တွယ်ခြင်း
            cls.is_connected = False
            return False

    @classmethod
    async def disconnect(cls) -> None:
        """MongoDB Client ချိတ်ဆက်မှုကို စနစ်တကျ ပိတ်သိမ်းသည်။"""
        if cls.client is not None:
            cls.client.close()
            cls.client = None
        cls.is_connected = False
