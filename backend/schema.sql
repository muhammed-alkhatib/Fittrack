CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE users (
    id SERIAL PRIMARY KEY,
    username VARCHAR(50) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    goal VARCHAR(50) -- Bulking, Cutting, Maintenance
);

CREATE TABLE workouts (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id),
    muscle_group VARCHAR(50),
    details JSONB
);

CREATE TABLE run_routes (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id),
    route GEOGRAPHY(LineString, 4326) NOT NULL,
    distance_meters FLOAT GENERATED ALWAYS AS (ST_Length(route)) STORED,
    avg_pace FLOAT, -- min/km
    duration INTERVAL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE meals (
    id SERIAL PRIMARY KEY,
    user_id INTEGER REFERENCES users(id),
    name VARCHAR(100),
    meal_type VARCHAR(20), -- Breakfast, Lunch, Dinner/Snacks
    calories INTEGER,
    protein INTEGER,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
