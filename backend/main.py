import os
from datetime import timedelta
from typing import Dict, List, Optional, Tuple, Any

import psycopg2
import psycopg2.extras
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from dotenv import load_dotenv

load_dotenv()

app = FastAPI()
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

def get_db():
    try:
        return psycopg2.connect(
            host=os.getenv("DB_HOST"),
            database=os.getenv("DB_NAME"),
            user=os.getenv("DB_USER"),
            password=os.getenv("DB_PASSWORD"),
        )
    except psycopg2.Error as error:
        raise HTTPException(status_code=503, detail="Database is unavailable.") from error

class RunRoute(BaseModel):
    user_id: Optional[int] = None
    coords: List[Tuple[float, float]] # [(lat, lon), ...]
    avg_pace: float
    duration_seconds: int


class MealCreate(BaseModel):
    user_id: Optional[int] = None
    name: str
    meal_type: str
    calories: int
    protein: float


class WorkoutCreate(BaseModel):
    user_id: Optional[int] = None
    muscle_group: str
    details: Dict[str, Any]

@app.post("/runs")
def save_run(run: RunRoute):
    if len(run.coords) < 2:
        raise HTTPException(status_code=422, detail="A route needs at least two coordinates.")
    conn = get_db()
    try:
        with conn:
            with conn.cursor() as cur:
                wkt = f"LINESTRING({', '.join(f'{lon} {lat}' for lat, lon in run.coords)})"
                cur.execute(
                    "INSERT INTO run_routes (user_id, route, avg_pace, duration) "
                    "VALUES (%s, ST_GeogFromText(%s), %s, %s * interval '1 second') "
                    "RETURNING id, distance_meters",
                    (run.user_id, wkt, run.avg_pace, run.duration_seconds),
                )
                run_id, distance = cur.fetchone()
        return {"id": run_id, "distance_meters": distance}
    except psycopg2.Error as error:
        raise HTTPException(status_code=500, detail="Could not save the run.") from error
    finally:
        conn.close()

@app.get("/runs/{user_id}")
def get_runs_for_user(user_id: int):
    conn = get_db()
    try:
        with conn.cursor() as cur:
            cur.execute("SELECT id, ST_AsGeoJSON(route), distance_meters, avg_pace FROM run_routes WHERE user_id = %s", (user_id,))
            return cur.fetchall()
    except psycopg2.Error as error:
        raise HTTPException(status_code=500, detail="Could not load run history.") from error
    finally:
        conn.close()


@app.get("/runs")
def get_runs(user_id: Optional[int] = None):
    conn = get_db()
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT id, user_id, ST_AsGeoJSON(route), distance_meters, avg_pace, "
                "EXTRACT(EPOCH FROM duration)::integer, created_at::text "
                "FROM run_routes WHERE user_id IS NOT DISTINCT FROM %s ORDER BY created_at DESC",
                (user_id,),
            )
            rows = cur.fetchall()
        return [
            {
                "id": row[0], "user_id": row[1], "route": row[2],
                "distance_meters": row[3], "avg_pace": row[4],
                "duration_seconds": row[5], "created_at": row[6],
            }
            for row in rows
        ]
    except psycopg2.Error as error:
        raise HTTPException(status_code=500, detail="Could not load run history.") from error
    finally:
        conn.close()


@app.post("/meals")
def create_meal(meal: MealCreate):
    conn = get_db()
    try:
        with conn:
            with conn.cursor() as cur:
                cur.execute(
                    "INSERT INTO meals (user_id, name, meal_type, calories, protein) "
                    "VALUES (%s, %s, %s, %s, %s) "
                    "RETURNING id, user_id, name, meal_type, calories, protein, created_at::text",
                    (meal.user_id, meal.name, meal.meal_type, meal.calories, round(meal.protein)),
                )
                row = cur.fetchone()
        return {
            "id": row[0], "user_id": row[1], "name": row[2], "meal_type": row[3],
            "calories": row[4], "protein": row[5], "created_at": row[6],
        }
    except psycopg2.Error as error:
        raise HTTPException(status_code=500, detail="Could not save the meal.") from error
    finally:
        conn.close()


@app.get("/nutrition/summary")
def nutrition_summary(user_id: Optional[int] = None):
    conn = get_db()
    try:
        with conn.cursor() as cur:
            cur.execute(
                "SELECT id, user_id, name, meal_type, calories, protein, created_at::text "
                "FROM meals WHERE created_at::date = CURRENT_DATE "
                "AND user_id IS NOT DISTINCT FROM %s ORDER BY created_at DESC",
                (user_id,),
            )
            rows = cur.fetchall()
            cur.execute(
                "SELECT CURRENT_DATE, ARRAY(SELECT DISTINCT created_at::date "
                "FROM meals WHERE created_at::date <= CURRENT_DATE "
                "AND user_id IS NOT DISTINCT FROM %s ORDER BY created_at::date DESC)",
                (user_id,),
            )
            today, logged_days = cur.fetchone()
        streak = 0
        streak_day = today if today in logged_days else today - timedelta(days=1)
        while streak_day in logged_days:
            streak += 1
            streak_day -= timedelta(days=1)
        meals = [
            {
                "id": row[0], "user_id": row[1], "name": row[2], "meal_type": row[3],
                "calories": row[4], "protein": row[5], "created_at": row[6],
            }
            for row in rows
        ]
        return {
            "calories": sum(meal["calories"] for meal in meals),
            "protein": sum(meal["protein"] for meal in meals),
            "streak": streak,
            "meals": meals,
        }
    except psycopg2.Error as error:
        raise HTTPException(status_code=500, detail="Could not load nutrition summary.") from error
    finally:
        conn.close()


@app.post("/workouts")
def save_workout(workout: WorkoutCreate):
    conn = get_db()
    try:
        with conn:
            with conn.cursor() as cur:
                cur.execute(
                    "INSERT INTO workouts (user_id, muscle_group, details) VALUES (%s, %s, %s) RETURNING id",
                    (workout.user_id, workout.muscle_group, psycopg2.extras.Json(workout.details)),
                )
                workout_id = cur.fetchone()[0]
        return {"id": workout_id, "message": "Workout saved."}
    except psycopg2.Error as error:
        raise HTTPException(status_code=500, detail="Could not save the workout.") from error
    finally:
        conn.close()
