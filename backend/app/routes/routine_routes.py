"""
Skincare Routine Timer & Logger API Endpoints များ (FastAPI APIRouter)။
"""

from typing import List

from fastapi import APIRouter, HTTPException, Query, status

from app.config.database import DatabaseManager
from app.controllers.routine_controller import RoutineController
from app.schemas.routine_schema import (
    CompletionLogSchema,
    ConflictAlertSchema,
    ConflictCheckRequestSchema,
    ProductCreateSchema,
    ProductResponseSchema,
    RoutineCreateSchema,
    RoutineResponseSchema,
    StreakSummarySchema,
    SyncPayloadRequestSchema,
    SyncPayloadResponseSchema,
)

router = APIRouter(prefix="/api/v1", tags=["Skincare Routine Sync API"])


@router.get("/health")
async def health_check() -> dict:
    """Server နှင့် Database အခြေအနေ စစ်ဆေးသည့် Endpoint ဖြစ်သည်။"""
    return {
        "status": "ok",
        "database_connected": DatabaseManager.is_connected,
        "storage_mode": "mongodb" if DatabaseManager.is_connected else "in_memory_fallback",
    }


@router.get("/routines/templates", response_model=List[RoutineResponseSchema])
async def get_starter_templates(
    user_id: str = Query(default="default_user"),
) -> List[RoutineResponseSchema]:
    """FR-1.4: အဆင်သင့် Routine နမူနာများ (Starter Templates) ကို ရယူသည်။"""
    return RoutineController.get_starter_templates(user_id=user_id)


@router.post("/routines/check-conflicts", response_model=List[ConflictAlertSchema])
async def check_routine_conflicts(
    payload: ConflictCheckRequestSchema,
) -> List[ConflictAlertSchema]:
    """FR-1.3: Active Ingredients ဓာတ်မတည့်မှု ရှိ/မရှိ စစ်ဆေးသည်။"""
    return RoutineController.check_ingredient_conflicts(payload.steps)


@router.get("/routines", response_model=List[RoutineResponseSchema])
async def list_routines(
    user_id: str = Query(default="default_user"),
) -> List[RoutineResponseSchema]:
    """FR-1.1: သိမ်းဆည်းထားသော Routine စာရင်းကို ရယူသည်။"""
    return await RoutineController.list_routines(user_id=user_id)


@router.post(
    "/routines",
    response_model=RoutineResponseSchema,
    status_code=status.HTTP_201_CREATED,
)
async def create_or_update_routine(
    payload: RoutineCreateSchema,
) -> RoutineResponseSchema:
    """FR-1.1 & FR-1.2: Routine အသစ် ဖန်တီးခြင်း သို့မဟုတ် ပြင်ဆင်ခြင်း။"""
    return await RoutineController.upsert_routine(payload)


@router.delete("/routines/{client_id}")
async def delete_routine(
    client_id: str,
    user_id: str = Query(default="default_user"),
) -> dict:
    """FR-1.1: Routine ကို Soft-Delete ပြုလုပ်သည်။"""
    deleted = await RoutineController.delete_routine(client_id=client_id, user_id=user_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Routine ကို ရှာမတွေ့ပါ။")
    return {"deleted": True, "client_id": client_id}


@router.get("/products", response_model=List[ProductResponseSchema])
async def list_products(
    user_id: str = Query(default="default_user"),
) -> List[ProductResponseSchema]:
    """FR-4.1 & FR-4.2: Product Shelf စာရင်းနှင့် PAO သက်တမ်းအခြေအနေများ ရယူသည်။"""
    return await RoutineController.list_products(user_id=user_id)


@router.post(
    "/products",
    response_model=ProductResponseSchema,
    status_code=status.HTTP_201_CREATED,
)
async def create_or_update_product(
    payload: ProductCreateSchema,
) -> ProductResponseSchema:
    """FR-4.1: အလှကုန်ပစ္စည်းအသစ် ထည့်သွင်းခြင်း သို့မဟုတ် ပြင်ဆင်ခြင်း။"""
    return await RoutineController.upsert_product(payload)


@router.delete("/products/{client_id}")
async def delete_product(
    client_id: str,
    user_id: str = Query(default="default_user"),
) -> dict:
    """Product Shelf မှ ပစ္စည်းကို Soft-Delete ပြုလုပ်သည်။"""
    deleted = await RoutineController.delete_product(client_id=client_id, user_id=user_id)
    if not deleted:
        raise HTTPException(status_code=404, detail="Product ကို ရှာမတွေ့ပါ။")
    return {"deleted": True, "client_id": client_id}


@router.get("/logs", response_model=List[CompletionLogSchema])
async def list_completion_logs(
    user_id: str = Query(default="default_user"),
) -> List[CompletionLogSchema]:
    """FR-3.3: Routine ပြီးမြောက်မှု မှတ်တမ်းများကို ရယူသည်။"""
    return await RoutineController.list_logs(user_id=user_id)


@router.post(
    "/logs",
    response_model=CompletionLogSchema,
    status_code=status.HTTP_201_CREATED,
)
async def create_completion_log(
    payload: CompletionLogSchema,
) -> CompletionLogSchema:
    """FR-3.2 & FR-3.3: Routine ပြီးမြောက်မှု မှတ်တမ်းအသစ် သိမ်းဆည်းသည်။"""
    return await RoutineController.upsert_log(payload)


@router.get("/logs/streaks", response_model=StreakSummarySchema)
async def get_streak_summary(
    user_id: str = Query(default="default_user"),
) -> StreakSummarySchema:
    """FR-3.2: လက်ရှိ Streak နှင့် အရှည်ဆုံး Streak စာရင်းအင်း ရယူသည်။"""
    logs = await RoutineController.list_logs(user_id=user_id)
    return RoutineController.calculate_streaks(logs)


@router.post("/sync", response_model=SyncPayloadResponseSchema)
async def sync_offline_data(
    payload: SyncPayloadRequestSchema,
) -> SyncPayloadResponseSchema:
    """NFR-3.2: Last-Write-Wins Timestamp စနစ်ဖြင့် Cloud Sync ပြုလုပ်သည်။"""
    return await RoutineController.sync_all(payload)
