from fastapi import APIRouter, Body, FastAPI, HTTPException

router = APIRouter(prefix="/api/exercises", tags=["Exercises"])

LEVELS = ["beginner", "intermediate", "advanced"]

# Dữ liệu mẫu, tuần 6 sẽ thay bằng PostgreSQL
EXERCISES = [
    {"id": 1, "name": "Bench Press", "muscle": "chest", "level": "beginner"},
    {"id": 2, "name": "Lat Pulldown", "muscle": "back", "level": "beginner"},
    {"id": 3, "name": "Squat", "muscle": "legs", "level": "intermediate"},
]


@router.get("")
def get_exercises(muscle: str | None = None, level: str | None = None):
    """Lọc bài tập theo nhóm cơ và độ khó. Sai level -> 400."""
    if level and level not in LEVELS:
        raise HTTPException(400, f"level phải là một trong {LEVELS}")
    return [
        e for e in EXERCISES
        if (not muscle or e["muscle"] == muscle)
        and (not level or e["level"] == level)
    ]


@router.get("/{exercise_id}")
def get_exercise(exercise_id: int):
    """Lấy 1 bài tập. Không có -> 404."""
    for e in EXERCISES:
        if e["id"] == exercise_id:
            return e
    raise HTTPException(404, "Không tìm thấy bài tập")


@router.post("", status_code=201)
def create_exercise(data: dict = Body(...)):
    """Thêm bài tập -> 201. Thiếu hoặc sai dữ liệu -> 400."""
    for field in ("name", "muscle", "level"):
        value = data.get(field)
        if not isinstance(value, str) or not value.strip():
            raise HTTPException(400, f"Thiếu hoặc sai trường '{field}'")
    if data["level"] not in LEVELS:
        raise HTTPException(400, f"level phải là một trong {LEVELS}")
    new = {
        "id": max((e["id"] for e in EXERCISES), default=0) + 1,
        "name": data["name"].strip(),
        "muscle": data["muscle"].strip(),
        "level": data["level"],
    }
    EXERCISES.append(new)
    return new


# Chạy thử riêng file này mà không cần sửa main.py
if __name__ == "__main__":
    import uvicorn

    app = FastAPI(title="Web Gym - Exercises API")
    app.include_router(router)
    uvicorn.run(app, host="127.0.0.1", port=8000)