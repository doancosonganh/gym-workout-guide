from fastapi import APIRouter, FastAPI

router = APIRouter(prefix="/api/exercises", tags=["Exercises"])

# Dữ liệu mẫu cho tuần 1, tuần 6 sẽ thay bằng PostgreSQL
SAMPLE_EXERCISES = [
    {"id": 1, "name": "Bench Press", "muscle": "chest", "level": "beginner"},
    {"id": 2, "name": "Lat Pulldown", "muscle": "back", "level": "beginner"},
    {"id": 3, "name": "Squat", "muscle": "legs", "level": "intermediate"},
]


@router.get("")
def get_exercises():
    """Trả về danh sách 3 bài tập mẫu."""
    return SAMPLE_EXERCISES


# Cho phép chạy thử riêng file này mà không cần sửa main.py
if __name__ == "__main__":
    import uvicorn

    app = FastAPI(title="Web Gym - Exercises API")
    app.include_router(router)
    uvicorn.run(app, host="127.0.0.1", port=8000)