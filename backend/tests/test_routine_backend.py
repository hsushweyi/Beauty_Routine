"""
Backend Business Logic၊ Conflict Rule Engine၊ PAO Calculator နှင့်
Last-Write-Wins Sync API များအတွက် Unit & Integration Tests များ။
"""

from datetime import datetime, timedelta, timezone

import pytest
from fastapi.testclient import TestClient

from app.controllers.routine_controller import RoutineController
from app.main import app
from app.models.routine_model import ConflictSeverity, ExpiryStatus, ProductCategory
from app.schemas.routine_schema import (
    CompletionLogSchema,
    ProductCreateSchema,
    RoutineCreateSchema,
    RoutineStepSchema,
    SyncPayloadRequestSchema,
)


@pytest.fixture(autouse=True)
def reset_store():
    """Test တစ်ခုချင်းစီ မစတင်မီ Memory Store ကို ရှင်းလင်းပေးသည်။"""
    RoutineController.reset_memory_store()
    yield
    RoutineController.reset_memory_store()


def test_ingredient_conflict_rule_engine_detects_high_risk():
    """FR-1.3: Retinol နှင့် Salicylic Acid (BHA) တွဲမိပါက High Risk သတိပေးချက် ထွက်ရမည်။"""
    steps = [
        RoutineStepSchema(
            id="s1",
            order_index=0,
            product_name="BHA Toner",
            category=ProductCategory.TONER,
            duration_seconds=30,
            active_ingredients=["Salicylic Acid"],
        ),
        RoutineStepSchema(
            id="s2",
            order_index=1,
            product_name="Retinol Night Serum",
            category=ProductCategory.SERUM,
            duration_seconds=60,
            active_ingredients=["Retinol"],
        ),
    ]
    alerts = RoutineController.check_ingredient_conflicts(steps)
    assert len(alerts) == 1
    assert alerts[0].severity == ConflictSeverity.HIGH_RISK
    assert "Retinol" in alerts[0].title_my


def test_ingredient_conflict_safe_combination():
    """FR-1.3: ဓာတ်မတည့်မှု မရှိသော Ingredients များတွင် သတိပေးချက် မရှိရပါ။"""
    steps = [
        RoutineStepSchema(
            id="s1",
            order_index=0,
            product_name="Hydrating Toner",
            category=ProductCategory.TONER,
            duration_seconds=30,
            active_ingredients=["Hyaluronic Acid"],
        ),
        RoutineStepSchema(
            id="s2",
            order_index=1,
            product_name="Barrier Cream",
            category=ProductCategory.MOISTURIZER,
            duration_seconds=60,
            active_ingredients=["Ceramides"],
        ),
    ]
    alerts = RoutineController.check_ingredient_conflicts(steps)
    assert alerts == []


def test_pao_expiry_statuses():
    """FR-4.1 & FR-4.2: PAO သက်တမ်း Active / Expiring Soon (<=14d) / Expired ခွဲခြားမှု စစ်ဆေးခြင်း။"""
    ref_now = datetime(2026, 6, 15, 12, 0, tzinfo=timezone.utc)

    # 6M PAO, opened 2026-01-01 -> expiry 2026-07-01 (16 days left -> Active)
    active_prod = ProductCreateSchema(
        client_id="p1",
        brand="BrandA",
        name="Serum A",
        opened_date=datetime(2026, 1, 1, tzinfo=timezone.utc),
        pao_months=6,
    )
    res_active = RoutineController.compute_product_expiry(active_prod, reference_time=ref_now)
    assert res_active.expiry_status == ExpiryStatus.ACTIVE
    assert res_active.days_remaining == 16

    # 6M PAO, opened 2025-12-25 -> expiry 2026-06-25 (10 days left -> Expiring Soon)
    soon_prod = ProductCreateSchema(
        client_id="p2",
        brand="BrandB",
        name="Serum B",
        opened_date=datetime(2025, 12, 25, tzinfo=timezone.utc),
        pao_months=6,
    )
    res_soon = RoutineController.compute_product_expiry(soon_prod, reference_time=ref_now)
    assert res_soon.expiry_status == ExpiryStatus.EXPIRING_SOON
    assert res_soon.days_remaining == 10

    # 3M PAO, opened 2026-01-01 -> expiry 2026-04-01 (Expired)
    expired_prod = ProductCreateSchema(
        client_id="p3",
        brand="BrandC",
        name="Vitamin C",
        opened_date=datetime(2026, 1, 1, tzinfo=timezone.utc),
        pao_months=3,
    )
    res_exp = RoutineController.compute_product_expiry(expired_prod, reference_time=ref_now)
    assert res_exp.expiry_status == ExpiryStatus.EXPIRED
    assert (res_exp.days_remaining or 0) < 0


def test_streak_calculation():
    """FR-3.2: နေ့စဉ် ပြီးမြောက်မှု မှတ်တမ်းများမှ Streak တွက်ချက်မှု စစ်ဆေးခြင်း။"""
    today = datetime(2026, 6, 15, 9, 0, tzinfo=timezone.utc)
    logs = [
        CompletionLogSchema(
            client_id="l1",
            routine_id="r1",
            routine_name="Morning",
            completed_at=today - timedelta(days=5),
        ),
        CompletionLogSchema(
            client_id="l2",
            routine_id="r1",
            routine_name="Morning",
            completed_at=today - timedelta(days=2),
        ),
        CompletionLogSchema(
            client_id="l3",
            routine_id="r1",
            routine_name="Morning",
            completed_at=today - timedelta(days=1),
        ),
        CompletionLogSchema(
            client_id="l4",
            routine_id="r1",
            routine_name="Night",
            completed_at=today,
        ),
    ]
    summary = RoutineController.calculate_streaks(logs, reference_date=today)
    assert summary.current_streak == 3
    assert summary.longest_streak == 3
    assert summary.total_completions == 4


@pytest.mark.asyncio
async def test_last_write_wins_sync():
    """NFR-3.2: updated_at Timestamp ပိုသစ်သော Data က အနိုင်ရသည့် LWW Sync စစ်ဆေးခြင်း။"""
    t1 = datetime(2026, 6, 15, 8, 0, tzinfo=timezone.utc)
    t2 = datetime(2026, 6, 15, 10, 0, tzinfo=timezone.utc)

    # Server တွင် t2 အချိန်ဖြင့် Routine သိမ်းထားမည်
    newer_routine = RoutineCreateSchema(
        client_id="r_lww",
        user_id="u1",
        name="Server Newer Routine",
        updated_at=t2,
    )
    await RoutineController.upsert_routine(newer_routine)

    # Client မှ t1 (ပိုဟောင်းသော) timestamp ဖြင့် Sync ပို့လာလျှင် Server version သာ ကျန်ရမည်
    older_client_routine = RoutineCreateSchema(
        client_id="r_lww",
        user_id="u1",
        name="Client Older Routine",
        updated_at=t1,
    )
    sync_res = await RoutineController.sync_all(
        SyncPayloadRequestSchema(
            user_id="u1",
            routines=[older_client_routine],
        )
    )
    assert len(sync_res.routines) == 1
    assert sync_res.routines[0].name == "Server Newer Routine"


def test_api_endpoints_crud_and_validation():
    """FastAPI Endpoint များနှင့် Step Duration (10s..1800s) Validation စစ်ဆေးခြင်း။"""
    client = TestClient(app)

    health = client.get("/api/v1/health")
    assert health.status_code == 200
    assert health.json()["status"] == "ok"

    templates = client.get("/api/v1/routines/templates")
    assert templates.status_code == 200
    assert len(templates.json()) == 2

    # 10 စက္ကန့်ထက် နည်းသော duration ကို Validation Error (422) ပြရမည် (FR-1.2)
    invalid_routine = {
        "client_id": "r_bad",
        "name": "Invalid Step Duration",
        "steps": [
            {
                "id": "s1",
                "order_index": 0,
                "product_name": "Cleanser",
                "category": "Cleanser",
                "duration_seconds": 5,
            }
        ],
    }
    bad_resp = client.post("/api/v1/routines", json=invalid_routine)
    assert bad_resp.status_code == 422

    # မှန်ကန်သော Routine ဖန်တီးခြင်း
    valid_routine = {
        "client_id": "r_good",
        "name": "Evening Retinol",
        "steps": [
            {
                "id": "s1",
                "order_index": 0,
                "product_name": "Vitamin C",
                "category": "Serum",
                "duration_seconds": 45,
                "active_ingredients": ["Vitamin C"],
            },
            {
                "id": "s2",
                "order_index": 1,
                "product_name": "Acne Spot Gel",
                "category": "Serum",
                "duration_seconds": 30,
                "active_ingredients": ["Benzoyl Peroxide"],
            },
        ],
    }
    ok_resp = client.post("/api/v1/routines", json=valid_routine)
    assert ok_resp.status_code == 201
    data = ok_resp.json()
    assert len(data["conflict_alerts"]) == 1
    assert data["conflict_alerts"][0]["severity"] == "high_risk"

    # Security Headers စစ်ဆေးခြင်း (NFR-4.1)
    assert "Strict-Transport-Security" in ok_resp.headers
    assert ok_resp.headers["X-Content-Type-Options"] == "nosniff"
    assert ok_resp.headers["X-Frame-Options"] == "DENY"

    # Soft Delete နှင့် 404 စစ်ဆေးခြင်း
    del_resp = client.delete("/api/v1/routines/r_good")
    assert del_resp.status_code == 200
    assert del_resp.json()["deleted"] is True

    missing_del = client.delete("/api/v1/routines/not_found_id")
    assert missing_del.status_code == 404


@pytest.mark.asyncio
async def test_incremental_sync_filters_by_last_synced_at():
    """NFR-3.2: last_synced_at နောက်ပိုင်း ပြောင်းလဲထားသော Data များကိုသာ ပြန်ပေးခြင်း စစ်ဆေးခြင်း။"""
    t_old = datetime(2026, 6, 1, 8, 0, tzinfo=timezone.utc)
    t_cutoff = datetime(2026, 6, 10, 0, 0, tzinfo=timezone.utc)
    t_new = datetime(2026, 6, 15, 10, 0, tzinfo=timezone.utc)

    await RoutineController.upsert_routine(
        RoutineCreateSchema(client_id="r_old", user_id="u2", name="Old", updated_at=t_old)
    )
    await RoutineController.upsert_routine(
        RoutineCreateSchema(client_id="r_new", user_id="u2", name="New", updated_at=t_new)
    )

    res = await RoutineController.sync_all(
        SyncPayloadRequestSchema(user_id="u2", last_synced_at=t_cutoff)
    )
    assert [r.client_id for r in res.routines] == ["r_new"]
